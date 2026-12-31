class_name SeaSpray
extends GPUParticles3D
## GPU sea spray driven by FFT foam. The particle shader samples the FFT textures directly, so no readback is needed.

@export var spray_enabled := true:
	set(value):
		spray_enabled = value
		emitting = value
		visible = value
@export_range(0.0, 2.0) var intensity := 1.0:
	set(value):
		intensity = value
		_set_param("intensity", value)
@export_range(1, 512) var max_particles := 512
@export_range(10.0, 200.0) var emission_radius := 80.0:
	set(value):
		emission_radius = value
		_set_param("radius", value)
		_update_bounds()
@export var min_particle_lifetime := 0.5
@export var max_particle_lifetime := 1.5
@export var particle_size := 0.35:
	set(value):
		particle_size = value
		_set_param("particle_size", value)
## Foam amount needed before spray appears.
@export_range(0.0, 1.5) var foam_threshold := 0.25:
	set(value):
		foam_threshold = value
		_set_param("foam_threshold", value)

var _process_material := ShaderMaterial.new()
var _ocean: OceanWater
var _fft: FFTOcean


func setup(fft: FFTOcean, ocean: OceanWater) -> void:
	_fft = fft
	_ocean = ocean
	_process_material.shader = preload("res://water_ext/shaders/sea_spray_process.gdshader")
	process_material = _process_material

	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var draw_material := ShaderMaterial.new()
	draw_material.shader = preload("res://water_ext/shaders/sea_spray_draw.gdshader")
	quad.material = draw_material
	draw_pass_1 = quad

	amount = max_particles
	lifetime = max_particle_lifetime
	local_coords = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw_order = GPUParticles3D.DRAW_ORDER_INDEX

	_process_material.set_shader_parameter("fft_normals", fft.normal_maps)
	_process_material.set_shader_parameter("fft_displacement", fft.displacement_maps)
	_process_material.set_shader_parameter("fft_tile_lengths", Vector3(FFTOcean.TILE_LENGTHS[0], FFTOcean.TILE_LENGTHS[1], FFTOcean.TILE_LENGTHS[2]))
	_process_material.set_shader_parameter("fft_displacement_scales", Vector3(fft.displacement_scale, fft.displacement_scale, fft.visual_scale))
	var wind_angle := deg_to_rad(fft.parameters[0].wind_direction)
	_process_material.set_shader_parameter("wind_dir", Vector2(sin(wind_angle), cos(wind_angle)))
	_process_material.set_shader_parameter("wind_speed", fft.wind_speed)
	_process_material.set_shader_parameter("min_lifetime", min_particle_lifetime)
	_process_material.set_shader_parameter("max_lifetime", max_particle_lifetime)
	_process_material.set_shader_parameter("intensity", intensity)
	_process_material.set_shader_parameter("radius", emission_radius)
	_process_material.set_shader_parameter("particle_size", particle_size)
	_process_material.set_shader_parameter("foam_threshold", foam_threshold)
	_update_bounds()
	spray_enabled = spray_enabled
	_update_center()


func _process(_delta: float) -> void:
	_update_center()
	if _fft != null and _fft.weather != null:
		var angle := deg_to_rad(_fft.wind_direction_deg)
		_process_material.set_shader_parameter("wind_dir", Vector2(sin(angle), cos(angle)))
		_process_material.set_shader_parameter("wind_speed", _fft.wind_speed)
		_process_material.set_shader_parameter("intensity", intensity * _fft.weather.spray_multiplier)
		_process_material.set_shader_parameter("fft_displacement_scales", Vector3(_fft.displacement_scale, _fft.displacement_scale, _fft.visual_scale))


func _update_center() -> void:
	# The switcher replaces the hull while the ocean and its spray stay alive.
	if not is_instance_valid(_ocean) or not is_instance_valid(_ocean.follow_target):
		return
	var center := _ocean.follow_target.global_position
	center.y = _ocean.global_position.y
	global_position = center
	_process_material.set_shader_parameter("center", center)


func _update_bounds() -> void:
	var extent := emission_radius + 20.0
	custom_aabb = AABB(Vector3(-extent, -20.0, -extent), Vector3(extent * 2.0, 40.0, extent * 2.0))


func _set_param(param: StringName, value: Variant) -> void:
	_process_material.set_shader_parameter(param, value)
