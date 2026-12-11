@tool
class_name OceanWater
extends Node3D
@export var tiles: Node3D
@export var follow_target: Node3D

# Simulation clock in seconds. Buoyancy and the shader both read this value.
var ocean_time := 0.0
var _clock_frame := -1

@onready var foam_sub_near: FoamSubviewport = $FoamSubViewport
@onready var foam_sub_far: FoamSubviewport = $FoamSubViewportFar
@onready var foam_top_depth: SubViewport = $TopDepth
@onready var foam_bottom_depth: SubViewport = $BottomDepth

@onready var top_depth_camera: Camera3D = $TopDepth/Camera3D
@onready var bottom_depth_camera: Camera3D = $BottomDepth/Camera3D

const ClipmapGrid = preload("res://water_ext/scripts/clipmap_grid.gd")
var clipmap: ClipmapGrid
var ocean_material: ShaderMaterial

enum WaveMode { GERSTNER, FFT }
# FFT drives rendering, WaterHeight queries (buoyancy) and the camera bound.
@export var wave_mode: WaveMode = WaveMode.FFT:
	set(value):
		wave_mode = value
		_apply_wave_mode()
var _fft: FFTOcean
var wake_field: WakeField
var _spray: SeaSpray

## Shared weather; a Normal-preset WeatherManager is created when none is assigned.
@export var weather: WeatherManager

@export_group("Sea spray")
@export var sea_spray_enabled := true:
	set(value):
		sea_spray_enabled = value
		if _spray != null:
			_spray.spray_enabled = value
@export_range(0.0, 2.0) var sea_spray_intensity := 1.0:
	set(value):
		sea_spray_intensity = value
		if _spray != null:
			_spray.intensity = value
@export_group("")

@export var current: OceanCurrentManager
@export var atmosphere_enabled := true
var _atmosphere: WeatherAtmosphere

func _ensure_weather() -> void:
	if current == null:
		current = OceanCurrentManager.new()
		add_child(current)
	if weather == null:
		weather = WeatherManager.new()
		add_child(weather)
	if atmosphere_enabled and _atmosphere == null:
		var env: Environment = null
		var sun: DirectionalLight3D = null
		for sibling in get_parent().get_children():
			if sibling is WorldEnvironment and env == null:
				env = sibling.environment
			elif sibling is DirectionalLight3D and sun == null:
				sun = sibling
		_atmosphere = WeatherAtmosphere.new()
		add_child(_atmosphere)
		_atmosphere.setup(weather, env, sun)


func _apply_wave_mode() -> void:
	if ocean_material == null or Engine.is_editor_hint():
		return
	_ensure_weather()
	if wave_mode == WaveMode.FFT and _fft == null:
		_fft = FFTOcean.new()
		add_child(_fft)
		_fft.start(ocean_material, weather)
		_spray = SeaSpray.new()
		_spray.spray_enabled = sea_spray_enabled
		_spray.intensity = sea_spray_intensity
		add_child(_spray)
		_spray.setup(_fft, follow_target, self)
	elif wave_mode == WaveMode.GERSTNER and _fft != null:
		if _spray != null:
			_spray.queue_free()
			_spray = null
		_fft.stop()
		_fft.queue_free()
		_fft = null
	if _fft == null:
		ocean_material.set_shader_parameter("use_fft", false)

@export_range(1, 120) var update_hz := 40.0

@export var near_foam: bool = true:
	set(value):
		near_foam = value
		set_foam_enabled(value, foam_sub_near)

@export var far_foam: bool = true:
	set(value):
		far_foam = value
		set_foam_enabled(value, foam_sub_far)

@export var depth_foam: bool = true:
	set(value):
		depth_foam = value
		set_depth_foam_enabled()

const HullMask = preload("res://water_ext/scripts/hull_water_mask.gd")
const MAX_HULL_MASKS := 8
var _mask_members: Array[Node] = []
var _active_masks: Array[HullMask] = []
var _mask_rows := PackedVector4Array()

var elapsed_s := 0.0
var ocean_settings: OceanSettings = preload("res://water_ext/resources/ocean_settings.tres")

func can_update(delta: float) -> bool:
	elapsed_s += delta
	return elapsed_s >= 1/update_hz

func _ready() -> void:
	_bind_clipmap()
	if not Engine.is_editor_hint() and wake_field == null:
		wake_field = WakeField.new()
		wake_field.material = ocean_material
		add_child(wake_field)
	ocean_settings.changed.connect(on_wave_data_changed)

# Tool scripts may reload while their generated surface is missing or replaced.
func _bind_clipmap() -> bool:
	if is_instance_valid(clipmap) and clipmap.is_inside_tree() and ocean_material != null:
		return true
	clipmap = get_node_or_null("Tiles/Clipmap") as ClipmapGrid
	ocean_material = clipmap.material_override as ShaderMaterial if clipmap != null else null
	if ocean_material == null:
		return false
	tiles = clipmap.get_parent_node_3d()
	ocean_settings.set_shader_params(ocean_material)
	if not Engine.is_editor_hint():
		ocean_material.set_shader_parameter("time", ocean_time)
	_mask_members.clear()
	_apply_wave_mode()
	foam_sub_near.bind_depth_maps(foam_top_depth, foam_bottom_depth)
	foam_sub_far.bind_depth_maps(foam_top_depth, foam_bottom_depth)
	set_foam_enabled(near_foam, foam_sub_near)
	set_foam_enabled(far_foam, foam_sub_far)
	set_depth_foam_enabled()
	return true

# Advances once per physics frame, so every caller sees the same time.
func physics_time(delta: float) -> float:
	var frame := Engine.get_physics_frames()
	if frame != _clock_frame and not get_tree().paused:
		_clock_frame = frame
		ocean_time += delta
		if ocean_material != null:
			ocean_material.set_shader_parameter("time", ocean_time)
	return ocean_time

func _physics_process(delta: float) -> void:
	if _bind_clipmap():
		ocean_material.set_shader_parameter("ocean_level", global_position.y)
	if !Engine.is_editor_hint():
		physics_time(delta)

func _process(delta) -> void:
	if not _bind_clipmap():
		return
	var wave_time := -1.0
	if !Engine.is_editor_hint():
		wave_time = ocean_time
		_update_hull_masks()
	var depth_coverage := foam_sub_far.capture_coverage
	update_patches_center()

	var update := can_update(delta)

	if(update):
		var capture_center := calc_capture_center()
		ocean_material.set_shader_parameter("foam_center", capture_center)
	
		if(near_foam):
			foam_sub_near.set_depth_coverage(depth_coverage)
			foam_sub_near.update(capture_center, elapsed_s, wave_time)
			if foam_sub_near.foam_texture != null:
				FoamSubviewport.bind_texture(ocean_material, &"foam_map_near", foam_sub_near.foam_texture)
				ocean_material.set_shader_parameter("foam_coverage", foam_sub_near.capture_coverage)

		if(far_foam):
			foam_sub_far.set_depth_coverage(depth_coverage)
			foam_sub_far.update(capture_center, elapsed_s, wave_time)
			if foam_sub_far.foam_texture != null:
				FoamSubviewport.bind_texture(ocean_material, &"foam_map_far", foam_sub_far.foam_texture)
				ocean_material.set_shader_parameter("foam_coverage_far", foam_sub_far.capture_coverage)
		
		if(depth_foam && (near_foam || far_foam)):
			update_depth_cameras(capture_center)
			foam_top_depth.render_target_update_mode = SubViewport.UPDATE_ONCE
			foam_bottom_depth.render_target_update_mode = SubViewport.UPDATE_ONCE

		elapsed_s = 0.0

func set_foam_enabled(value: bool, subviewport: FoamSubviewport) -> void:
	if is_node_ready() and ocean_material != null:
		ocean_material.set_shader_parameter("far_foam_enabled", far_foam)
		ocean_material.set_shader_parameter("near_foam_enabled", near_foam)
		subviewport.set_enabled(value)
		var map := &"foam_map_near" if subviewport == foam_sub_near else &"foam_map_far"
		FoamSubviewport.bind_texture(ocean_material, map, subviewport.foam_texture)

func set_depth_foam_enabled() -> void:
	if is_node_ready() and ocean_material != null:
		ocean_material.set_shader_parameter("depth_foam_enabled", depth_foam)

		top_depth_camera.visible = depth_foam
		bottom_depth_camera.visible = depth_foam

func update_depth_cameras(center: Vector2) -> void:
	top_depth_camera.size = foam_sub_far.capture_coverage
	top_depth_camera.global_position.x = center.x
	top_depth_camera.global_position.z = center.y

	bottom_depth_camera.size = foam_sub_far.capture_coverage
	bottom_depth_camera.global_position.x = center.x
	bottom_depth_camera.global_position.z = center.y

	var top_mesh: QuadMesh = top_depth_camera.get_node("MeshInstance3D").mesh
	var bottom_mesh: QuadMesh = bottom_depth_camera.get_node("MeshInstance3D").mesh
	top_mesh.size = Vector2.ONE * foam_sub_far.capture_coverage
	bottom_mesh.size = top_mesh.size

# Upper bound of the surface height in world Y, including the shader's detail noise.
func get_surface_bound() -> float:
	if _fft != null:
		return global_position.y + _fft.max_displacement() + 0.05
	var amplitude_sum := 0.0
	for wave in ocean_settings.waves:
		if wave:
			amplitude_sum += absf(wave.amplitude)
	return global_position.y + amplitude_sum + 0.05

func get_effective_wave_height() -> float:
	return _fft.effective_wave_height if _fft != null else weather.significant_wave_height


func get_focus_xz() -> Variant:
	if is_instance_valid(follow_target):
		return Vector2(follow_target.global_position.x, follow_target.global_position.z)
	var camera := get_camera()
	if is_instance_valid(camera):
		return Vector2(camera.global_position.x, camera.global_position.z)
	return null

func get_camera() -> Camera3D:
	var camera: Camera3D
	if Engine.is_editor_hint():
		camera = Engine.get_singleton(&"EditorInterface").get_editor_viewport_3d(0).get_camera_3d()
	else:
		camera = get_viewport().get_camera_3d()

	return camera

func calc_capture_center() -> Vector2:
	var focus: Variant = get_focus_xz()
	if focus == null:
		return Vector2.ZERO

	var meters_per_texel := float(foam_sub_near.capture_coverage) / foam_sub_near.size.x
	var intervals_in_meter := floori(1/meters_per_texel)
	var snap_dist = meters_per_texel * intervals_in_meter
	if is_nan(snap_dist):
		return Vector2.ZERO
		
	var capture_center = (focus as Vector2).snapped(Vector2.ONE * snap_dist)

	return capture_center

func update_patches_center():
	var focus: Variant = get_focus_xz()
	if focus == null:
		return

	var snap_distance := clipmap.snap_spacing()
	
	var snapped_xz = (focus as Vector2).snapped(Vector2.ONE * snap_distance)
	tiles.global_position.x = snapped_xz.x
	tiles.global_position.z = snapped_xz.y

func on_wave_data_changed():
	if ocean_material != null:
		ocean_settings.set_shader_params(ocean_material)


func _update_hull_masks() -> void:
	var members := get_tree().get_nodes_in_group(&"hull_water_masks")
	if members != _mask_members:
		_mask_members = members
		_active_masks.clear()
		var layers: Array[Image] = []
		for member in members:
			var mask := member as HullMask
			if mask == null or mask.get_world_3d() != get_world_3d():
				continue
			if mask.sections == null or mask.sections.get_size() != Vector2i(512, 192) or mask.sections.get_format() != Image.FORMAT_RGH:
				push_error("Hull water mask needs a 512 × 192 RGH section map: " + str(mask.get_path()))
				continue
			if layers.size() == MAX_HULL_MASKS:
				push_warning("Ocean supports eight simultaneous hull water masks.")
				break
			layers.append(mask.sections)
			_active_masks.append(mask)
		if not layers.is_empty():
			var atlas := Texture2DArray.new()
			if atlas.create_from_images(layers) == OK:
				ocean_material.set_shader_parameter("hull_sections", atlas)
			else:
				_active_masks.clear()
				push_error("Could not upload hull water masks.")
		ocean_material.set_shader_parameter("hull_count", _active_masks.size())
		_mask_rows.resize(3 * MAX_HULL_MASKS)

	for i in _active_masks.size():
		var mask := _active_masks[i]
		var pose := mask.get_global_transform_interpolated() if mask.is_physics_interpolated_and_enabled() else mask.global_transform
		var local := pose.affine_inverse()
		var rows := local.basis.transposed()
		for axis in 3:
			var row := rows[axis]
			_mask_rows[3*i + axis] = Vector4(row.x, row.y, row.z, local.origin[axis])
	if not _active_masks.is_empty():
		ocean_material.set_shader_parameter("hull_rows", _mask_rows)
