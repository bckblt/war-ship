class_name OceanV2Clipmap
extends Node3D

const Grid := preload("res://ocean_v2/render/clipmap_mesh.gd")
const WATER_SHADER := preload("res://ocean_v2/render/water.gdshader")
const CENTER_SPACING_M := 0.5
const RING_COUNT := 6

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
			_upload_spectrum()
			water_material.set_shader_parameter("center_xz", _last_center)

var _levels: Array[MeshInstance3D] = []
var _last_center := Vector2.INF
var _uploaded_snapshot: WaveSpectrum.Snapshot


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
	var ring_mesh := Grid.build(true)
	for level in range(RING_COUNT + 1):
		var grid := MeshInstance3D.new()
		grid.name = "Center" if level == 0 else "Ring%d" % level
		grid.mesh = Grid.build(false) if level == 0 else ring_mesh
		grid.material_override = water_material
		grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grid.top_level = true
		grid.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(grid)
		_levels.append(grid)
	spectrum.changed.connect(_upload_spectrum)
	_upload_spectrum()
	_snap_grids()


func _process(_delta: float) -> void:
	_snap_grids()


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
		grid.global_transform = Transform3D(Basis.from_scale(Vector3(spacing, 1.0, spacing)),
				Vector3(origin.x, SeaState.SEA_LEVEL_Y_M, origin.y))
		grid.set_instance_shader_parameter("inner_shift_m", finer_center - origin)
		finer_center = origin


func _upload_phases(simulation_time: float) -> void:
	if _levels.is_empty():
		return
	var snapshot := spectrum.get_snapshot(simulation_time)
	if snapshot == _uploaded_snapshot:
		return
	if _uploaded_snapshot == null or snapshot.coefficients != _uploaded_snapshot.coefficients:
		_upload_coefficients(snapshot)
	water_material.set_shader_parameter("simulation_time_s", snapshot.simulation_time_s)
	if not snapshot.phase_offsets_rad.is_empty():
		water_material.set_shader_parameter("phase_offsets_rad", snapshot.phase_offsets_rad)
	_uploaded_snapshot = snapshot


func _upload_spectrum() -> void:
	_uploaded_snapshot = null
	_upload_phases(clock.simulation_time_s if is_instance_valid(clock) else 0.0)


func _upload_coefficients(snapshot: WaveSpectrum.Snapshot) -> void:
	var coefficients := snapshot.coefficients
	var fade_starts_m := PackedFloat32Array()
	fade_starts_m.resize(coefficients.size())
	for i in range(coefficients.size()):
		var wave := coefficients[i]
		var k := Vector2(wave.x, wave.y)
		# At each ring entrance, radius / INNER is its cell spacing. Fade
		# between four and two samples per wavelength, beyond the center.
		var wavelength_m := TAU / k.length()
		fade_starts_m[i] = maxf(Grid.OUTER * CENTER_SPACING_M, Grid.INNER * wavelength_m / 4.0)
	water_material.set_shader_parameter("wave_count", coefficients.size())
	if not coefficients.is_empty():
		water_material.set_shader_parameter("wave_coefficients", coefficients)
		water_material.set_shader_parameter("fade_starts_m", fade_starts_m)
	var height_bound := snapshot.displacement_bound_m()
	for grid in _levels:
		grid.custom_aabb = AABB(Vector3(-Grid.OUTER, -height_bound, -Grid.OUTER),
				Vector3(2 * Grid.OUTER, 2.0 * height_bound, 2 * Grid.OUTER))
