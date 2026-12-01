class_name WeatherAtmosphere
extends GPUParticles3D
## Drives fog, sky brightness, sunlight and camera-following rain from a WeatherManager.

const RAIN_BUDGET := 2048

@export var weather: WeatherManager
@export var environment: Environment
@export var sun: DirectionalLight3D

@export_group("Effect intensities")
## 0 keeps the authored value; 1 applies the full weather multiplier.
@export_range(0.0, 1.0) var fog_effect := 1.0
@export_range(0.0, 1.0) var sky_effect := 1.0
@export_range(0.0, 1.0) var sun_effect := 1.0
@export_range(0.0, 2.0) var rain_intensity := 1.0
@export var rain_enabled := true
@export_range(1, RAIN_BUDGET) var max_rain_particles := RAIN_BUDGET
@export var rain_radius := 22.0
@export_group("")

var _base_fog_density := 0.0
var _base_fog_energy := 1.0
var _base_ambient := 1.0
var _base_sky := 1.0
var _base_ground := 1.0
var _base_sun := 1.0
var _sky_material: ProceduralSkyMaterial
var _rain_material := ShaderMaterial.new()


func setup(weather_state: WeatherManager, env: Environment, sun_light: DirectionalLight3D) -> void:
	weather = weather_state
	environment = env
	sun = sun_light
	if environment != null:
		_base_fog_density = environment.fog_density
		_base_fog_energy = environment.fog_light_energy
		_base_ambient = environment.ambient_light_energy
		if environment.sky != null:
			_sky_material = environment.sky.sky_material as ProceduralSkyMaterial
			if _sky_material != null:
				_base_sky = _sky_material.sky_energy_multiplier
				_base_ground = _sky_material.ground_energy_multiplier
	if sun != null:
		_base_sun = sun.light_energy
	_setup_rain()


func _setup_rain() -> void:
	_rain_material.shader = preload("res://water_ext/shaders/rain_process.gdshader")
	process_material = _rain_material
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var draw := ShaderMaterial.new()
	draw.shader = preload("res://water_ext/shaders/rain_draw.gdshader")
	quad.material = draw
	draw_pass_1 = quad
	amount = mini(max_rain_particles, RAIN_BUDGET)
	lifetime = 4.0
	local_coords = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-1000.0, -1000.0, -1000.0), Vector3(2000.0, 2000.0, 2000.0))
	emitting = false


func _process(_delta: float) -> void:
	if weather == null:
		return
	_apply_atmosphere()
	_update_rain()


func _apply_atmosphere() -> void:
	if environment != null:
		environment.fog_density = _base_fog_density * lerpf(1.0, weather.fog_multiplier, fog_effect)
		environment.fog_light_energy = _base_fog_energy * lerpf(1.0, weather.sky_multiplier, sky_effect)
		environment.ambient_light_energy = _base_ambient * lerpf(1.0, weather.sky_multiplier, sky_effect)
		if _sky_material != null:
			var k := lerpf(1.0, weather.sky_multiplier, sky_effect)
			_sky_material.sky_energy_multiplier = _base_sky * k
			_sky_material.ground_energy_multiplier = _base_ground * k
	if sun != null:
		sun.light_energy = _base_sun * lerpf(1.0, weather.sun_multiplier, sun_effect)


func _update_rain() -> void:
	var rain := clampf(weather.rain_amount * rain_intensity, 0.0, 1.0) if rain_enabled else 0.0
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		global_position = cam.global_position
		_rain_material.set_shader_parameter("center", cam.global_position)
	amount = mini(max_rain_particles, RAIN_BUDGET)
	_rain_material.set_shader_parameter("radius", rain_radius)
	_rain_material.set_shader_parameter("amount", rain)
	var drift := weather.get_wind_direction_vector() * weather.wind_speed * 0.15
	_rain_material.set_shader_parameter("wind_drift", drift)
	emitting = rain > 0.01
