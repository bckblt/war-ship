class_name OceanV2Clipmap
extends Node3D

const Grid := preload("res://ocean_v2/render/clipmap_mesh.gd")
const HullMask := preload("res://water_ext/scripts/hull_water_mask.gd")
const WATER_SHADER := preload("res://ocean_v2/render/water.gdshader")
const CENTER_SPACING_M := 0.5
const RING_COUNT := 6
const LEVEL_COUNT := RING_COUNT + 1
const MAX_HULL_MASKS := 8

var spectrum := WaveSpectrum.new(null):
	set(value):
		if spectrum == value:
			return
		if not _levels.is_empty():
			spectrum.changed.disconnect(_upload_spectrum)
		spectrum = value if value != null else WaveSpectrum.new(null)
		if not _levels.is_empty():
			spectrum.changed.connect(_upload_spectrum)
			_upload_spectrum()

@export var sea_state: SeaState:
	get:
		return spectrum.sea_state
	set(value):
		spectrum.sea_state = value
@export var clock: OceanClock:
	set(value):
		if clock == value:
			return
		if is_instance_valid(clock):
			clock.time_changed.disconnect(_upload_phases)
		clock = value
		if clock != null:
			clock.time_changed.connect(_upload_phases)
			_upload_phases(clock.simulation_time_s)
@export var follow_target: Node3D
## When assigned, this ocean renders and samples the controller's live spectrum.
@export var weather_controller: WeatherController:
	set(value):
		if weather_controller == value:
			return
		if is_instance_valid(weather_controller):
			weather_controller.clock_changed.disconnect(_on_weather_clock_changed)
		weather_controller = value
		if weather_controller != null:
			weather_controller.clock_changed.connect(_on_weather_clock_changed)
			if is_node_ready():
				clock = weather_controller.clock
				spectrum = weather_controller.spectrum

## Optical parameters for this ocean. Each instance owns its wave uniforms.
@export var water_material: ShaderMaterial:
	set(preset):
		if preset == water_material:
			return
		water_material = preset.duplicate() as ShaderMaterial if preset != null else ShaderMaterial.new()
		if water_material.shader != WATER_SHADER:
			water_material.shader = WATER_SHADER
		if not _levels.is_empty():
			for grid in _levels:
				grid.material_override = water_material
			_uploaded_snapshot = null
			_uniforms.clear()
			_upload_spectrum()
			water_material.set_shader_parameter("center_xz", _last_center)
			if is_inside_tree():
				_update_hull_masks()

var _levels: Array[MeshInstance3D] = []
var _inner_shifts := PackedVector2Array()
var _last_center := Vector2.INF
var _uploaded_snapshot: WaveSpectrum.Snapshot
var _uniforms: Dictionary[StringName, Variant] = {}
var _fade_starts_m := PackedFloat32Array()
var _height_bound_m := -1.0
var _overlap_data: Image
var _overlap_texture: ImageTexture
var _hull_material: ShaderMaterial
var _hull_layers: Array[Image] = []
var _hull_atlas: Texture2DArray
var _hull_poses: Array[Transform3D] = []


func _ready() -> void:
	if weather_controller != null:
		clock = weather_controller.clock
		spectrum = weather_controller.spectrum
	if clock == null:
		push_error("OceanV2Clipmap requires an OceanClock.")
		set_process(false)
		return
	if sea_state == null:
		sea_state = SeaState.new()
	if water_material == null:
		water_material = ShaderMaterial.new()
	_inner_shifts.resize(LEVEL_COUNT)
	var ring_mesh := Grid.build(true)
	for level in LEVEL_COUNT:
		var grid := MeshInstance3D.new()
		grid.name = "Center" if level == 0 else "Ring%d" % level
		grid.mesh = Grid.build(false) if level == 0 else ring_mesh
		grid.material_override = water_material
		grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grid.top_level = true
		grid.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(grid)
		grid.set_instance_shader_parameter("lod_level", level)
		_levels.append(grid)
	spectrum.changed.connect(_upload_spectrum)
	_upload_spectrum()
	_snap_grids()
	_update_hull_masks()


func _process(_delta: float) -> void:
	_snap_grids()
	_update_hull_masks()


func _update_hull_masks() -> void:
	var layers: Array[Image] = []
	var poses: Array[Transform3D] = []
	for member in get_tree().get_nodes_in_group(&"hull_water_masks"):
		var mask := member as HullMask
		if mask == null or mask.get_world_3d() != get_world_3d():
			continue
		var sections := mask.sections
		if sections == null or sections.get_size() != Vector2i(512, 192) or sections.get_format() != Image.FORMAT_RGH:
			continue
		var pose := mask.global_transform
		if mask.is_physics_interpolated_and_enabled():
			pose = mask.get_global_transform_interpolated()
		if pose.basis.determinant() == 0.0:
			continue
		layers.append(sections)
		poses.append(pose)
		if layers.size() == MAX_HULL_MASKS:
			break

	# Ship motion changes only the inverse transforms. The baked layers stay on the GPU.
	var layers_changed := layers != _hull_layers
	if layers_changed:
		_hull_layers = layers
		_hull_atlas = null
		if not layers.is_empty():
			_hull_atlas = Texture2DArray.new()
			if _hull_atlas.create_from_images(layers) != OK:
				push_error("Could not upload Ocean V2 hull water masks.")
				_hull_atlas = null
	var rebind := water_material != _hull_material
	if rebind or layers_changed:
		_set_uniform(&"hull_sections", _hull_atlas)
		_set_uniform(&"hull_count", layers.size() if _hull_atlas != null else 0)
	if (rebind or poses != _hull_poses) and not poses.is_empty():
		var hull_rows := PackedVector4Array()
		hull_rows.resize(3 * MAX_HULL_MASKS)
		for i in poses.size():
			var world_to_mask := poses[i].affine_inverse()
			var rows := world_to_mask.basis.transposed()
			for axis in 3:
				var row := rows[axis]
				hull_rows[3 * i + axis] = Vector4(row.x, row.y, row.z, world_to_mask.origin[axis])
		_set_uniform(&"hull_rows", hull_rows)
	_hull_material = water_material
	_hull_poses = poses


func _on_weather_clock_changed(source: OceanClock) -> void:
	clock = source


func sample_surface(world_xz: Vector2, simulation_time: float) -> WaveSampler.SurfaceSample:
	return WaveSampler.sample_snapshot(world_xz, spectrum.get_snapshot(simulation_time))


func _snap_grids() -> void:
	var target := follow_target.global_position if is_instance_valid(follow_target) else global_position
	var center := (Vector2(target.x, target.z) / CENTER_SPACING_M).floor() * CENTER_SPACING_M
	if center == _last_center:
		return
	_last_center = center
	water_material.set_shader_parameter("center_xz", center)
	var finer_center := center
	for level in range(_levels.size()):
		var spacing := CENTER_SPACING_M * (1 << level)
		var origin := (center / spacing).floor() * spacing
		var grid := _levels[level]
		var pose := Transform3D(Basis.from_scale(Vector3(spacing, 1.0, spacing)),
				Vector3(origin.x, SeaState.SEA_LEVEL_Y_M, origin.y))
		if grid.global_transform != pose:
			grid.global_transform = pose
		var shift := finer_center - origin
		if shift != _inner_shifts[level]:
			_inner_shifts[level] = shift
			grid.set_instance_shader_parameter("inner_shift_m", shift)
		finer_center = origin


func _upload_phases(simulation_time: float) -> void:
	if _levels.is_empty():
		return
	var snapshot := spectrum.get_snapshot(simulation_time)
	if snapshot == _uploaded_snapshot:
		return
	var coefficients_changed := _uploaded_snapshot == null or snapshot.coefficients != _uploaded_snapshot.coefficients
	var phases_changed := _uploaded_snapshot == null or snapshot.phase_offsets_rad != _uploaded_snapshot.phase_offsets_rad
	if coefficients_changed:
		_upload_coefficients(snapshot)
	if _uploaded_snapshot == null or snapshot.simulation_time_s != _uploaded_snapshot.simulation_time_s:
		water_material.set_shader_parameter("simulation_time_s", snapshot.simulation_time_s)
	if phases_changed and not snapshot.phase_offsets_rad.is_empty():
		_set_uniform(&"phase_offsets_rad", snapshot.phase_offsets_rad.slice(0, WaveSpectrum.BIN_COUNT))
	if (coefficients_changed or phases_changed) and _overlap_data != null:
		_upload_overlapping_waves(snapshot)
	_uploaded_snapshot = snapshot


func _upload_spectrum() -> void:
	_upload_phases(clock.simulation_time_s if is_instance_valid(clock) else 0.0)


func _set_uniform(parameter: StringName, value: Variant) -> void:
	if _uniforms.has(parameter) and _uniforms[parameter] == value:
		return
	_uniforms[parameter] = value
	water_material.set_shader_parameter(parameter, value)


func _wave_layout_changed(coefficients: PackedVector4Array) -> bool:
	if _uploaded_snapshot == null or coefficients.size() != _uploaded_snapshot.coefficients.size():
		return true
	for i in coefficients.size():
		var previous := _uploaded_snapshot.coefficients[i]
		if coefficients[i].x != previous.x or coefficients[i].y != previous.y:
			return true
	return false


func _update_wave_layout(coefficients: PackedVector4Array) -> void:
	var bins := WaveSpectrum.BIN_COUNT
	var bank_count := ceili(float(coefficients.size()) / bins)
	_fade_starts_m.resize(coefficients.size())
	for i in range(coefficients.size()):
		var wave := coefficients[i]
		var k := Vector2(wave.x, wave.y)
		var wavelength_m := TAU / k.length()
		_fade_starts_m[i] = maxf(Grid.OUTER * CENTER_SPACING_M, Grid.INNER * wavelength_m / 4.0)
	var lod_bins := PackedInt32Array()
	lod_bins.resize(maxi(1, bank_count) * LEVEL_COUNT)
	lod_bins.fill(0)
	for bank in bank_count:
		var count := mini(bins, coefficients.size() - bank * bins)
		for level in LEVEL_COUNT:
			# The common center can lie up to one coarse cell from the ring origin.
			# Keep that margin so snapping cannot cull a wave at the stitched inner edge.
			var spacing := CENTER_SPACING_M * (1 << level)
			var min_radius := 0.0 if level == 0 else (Grid.INNER - 1) * spacing
			while count > 0 and 2.0 * _fade_starts_m[bank * bins + count - 1] <= min_radius:
				count -= 1
			lod_bins[bank * LEVEL_COUNT + level] = count
	_set_uniform(&"lod_bins", lod_bins.slice(0, LEVEL_COUNT))
	if not coefficients.is_empty():
		_set_uniform(&"fade_starts_m", _fade_starts_m.slice(0, bins))
	var overlaps := maxi(0, bank_count - 1)
	_set_uniform(&"overlap_count", overlaps)
	if overlaps == 0:
		_overlap_data = null
		_overlap_texture = null
		_set_uniform(&"overlapping_waves", null)
	else:
		if _overlap_data == null or _overlap_data.get_height() != overlaps:
			_overlap_data = Image.create_empty(2 * bins + LEVEL_COUNT, overlaps, false, Image.FORMAT_RGBAF)
			_overlap_texture = null
		# Each texture row ends with the seven loop limits for that spectrum.
		for row in overlaps:
			for level in LEVEL_COUNT:
				var count := lod_bins[(row + 1) * LEVEL_COUNT + level]
				_overlap_data.set_pixel(2 * bins + level, row, Color(count, 0.0, 0.0))


func _upload_coefficients(snapshot: WaveSpectrum.Snapshot) -> void:
	var coefficients := snapshot.coefficients
	if _wave_layout_changed(coefficients):
		_update_wave_layout(coefficients)
	if not coefficients.is_empty():
		_set_uniform(&"wave_coefficients", coefficients.slice(0, WaveSpectrum.BIN_COUNT))
	# Round outwards so small weather changes can share conservative mesh bounds.
	var height_bound := ceilf(snapshot.displacement_bound_m())
	if height_bound == _height_bound_m:
		return
	_height_bound_m = height_bound
	for grid in _levels:
		grid.custom_aabb = AABB(Vector3(-Grid.OUTER, -height_bound, -Grid.OUTER),
				Vector3(2 * Grid.OUTER, 2.0 * height_bound, 2 * Grid.OUTER))


func _upload_overlapping_waves(snapshot: WaveSpectrum.Snapshot) -> void:
	var bins := WaveSpectrum.BIN_COUNT
	for row in _overlap_data.get_height():
		for column in bins:
			var i := (row + 1) * bins + column
			if i >= snapshot.coefficients.size():
				break
			var wave := snapshot.coefficients[i]
			_overlap_data.set_pixel(2 * column, row, Color(wave.x, wave.y, wave.z, wave.w))
			_overlap_data.set_pixel(2 * column + 1, row,
					Color(snapshot.phase_offsets_rad[i], _fade_starts_m[i], 0.0, 0.0))
	if _overlap_texture == null:
		_overlap_texture = ImageTexture.create_from_image(_overlap_data)
	else:
		_overlap_texture.update(_overlap_data)
	_set_uniform(&"overlapping_waves", _overlap_texture)
