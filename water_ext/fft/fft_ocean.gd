class_name FFTOcean
extends Node
## Runs one FFT cascade and feeds its textures to the ocean ShaderMaterial.

const MAP_SIZE := 256

# Cascade layout: two physical cascades (sampled by CPU height queries) plus one visual-only detail cascade.
const TILE_LENGTHS := [256.0, 64.0, 16.0]
const WAVENUMBER_BANDS := [Vector2(0.0, 0.8), Vector2(0.8, 3.5), Vector2(3.5, 1.0e9)] # rad/m, no overlap
const PHYSICAL_CASCADES := 2
const VISUAL_LIMIT := 0.025 # Max visual-only displacement, metres
const SEEDS := [Vector2i(0, 0), Vector2i(173, 911), Vector2i(-421, 337)]

@export var wind_speed := 10.0
# Shared by the physical cascades so their relative energy follows the spectrum.
# Calibrated: raw combined sigma ~2.57 m (cascades 256 m: 2.565, 64 m: 0.147), so 0.195 gives Hs (4*sigma) of ~2 m.
@export var displacement_scale := 0.195
# Raw visual cascade peak is ~0.144 m, so 0.17 keeps it within VISUAL_LIMIT.
@export var visual_scale := 0.17
@export var normal_scale := 0.195
@export var visual_normal_scale := 0.3

@export_group("Foam")
## Jacobian below which a cascade starts producing foam (1 = flat surface, lower = more compression needed).
@export_range(0.5, 1.0) var foam_threshold := 0.93
## Accumulation speed (upstream foam_amount units).
@export_range(0.0, 10.0) var foam_accumulation := 4.0
## Decay per second; higher fades foam faster.
@export_range(0.1, 10.0) var foam_decay := 1.5
## Final visibility multiplier applied in the ocean shader.
@export_range(0.0, 2.0) var foam_intensity := 1.0
@export_group("")

var generator: WaveGenerator
var parameters: Array[WaveCascadeParameters] = []
var displacement_maps := Texture2DArrayRD.new()
var normal_maps := Texture2DArrayRD.new()
var _material: ShaderMaterial

## Optional shared weather; drives wind speed, direction and target Hs.
var weather: WeatherManager
var wind_direction_deg := 0.0
const WEATHER_HZ := 10.0
const BASE_DISPLACEMENT_SCALE := 0.195
const BASE_VISUAL_SIGMA := 0.035
const WEATHER_WIND_EPSILON := 0.02
const WEATHER_DIR_EPSILON := 0.1
var _weather_wait := 0.0
## Per-cascade response time (s) to wind changes; a cascade reaches ~95 % of a new state after this time.
@export var response_times := PackedFloat32Array([180.0, 60.0, 15.0])
## Multiplies the simulated time used by the response filters (testing only).
@export var response_time_scale := 1.0
var _eff_wind: Array[float] = [10.0, 10.0, 10.0] # sustained wind each cascade currently responds to
var _eff_dir: Array[float] = [0.0, 0.0, 0.0] # radians
var _eff_hs := 2.0
var effective_wave_height: float:
	get: return _eff_hs
var _applied_wind: Array[float] = [-1.0, -1.0, -1.0]
var _applied_dir: Array[float] = [1.0e9, 1.0e9, 1.0e9]
# Measured raw (scale = 1) height sigma per wind speed: x = wind m/s, y = physical cascades, z = visual cascade.
const RAW_SIGMA_TABLE: Array[Vector3] = [
	Vector3(3.0, 1.133, 0.0265),
	Vector3(6.0, 1.707, 0.0309),
	Vector3(10.0, 2.569, 0.035),
	Vector3(16.0, 3.112, 0.038),
	Vector3(24.0, 4.490, 0.0414),
]

const READBACK_HZ := 30.0

# The device can finish a readback after a combat scene restart. Keep only the
# request alive until then, never an instance lambda bound to the old ocean.
class Readback:
	var source: WeakRef
	var started := Time.get_ticks_usec()
	var frame := Engine.get_process_frames()
	var scale: float
	var layers: Array[PackedByteArray] = []
	var pending := PHYSICAL_CASCADES

var _readback_wait := 0.0
var _readback: Readback
var last_latency_msec := 0.0
var last_latency_frames := 0
var snapshot_count := 0

# Largest combined raw displacement per unit of displacement_scale (~8.7 m measured), with margin.
const RAW_PEAK_HEIGHT := 12.0


func start(material: ShaderMaterial, weather_state: WeatherManager = null) -> void:
	_material = material
	weather = weather_state
	if weather != null:
		wind_speed = weather.wind_speed
		wind_direction_deg = rad_to_deg(weather.wind_direction)
		for i in TILE_LENGTHS.size():
			_eff_wind[i] = weather.sustained_wind_speed
			_eff_dir[i] = weather.wind_direction
		_eff_hs = weather.significant_wave_height
		var s := _scales_for(_eff_wind[0], _eff_hs, _eff_wind[2])
		displacement_scale = s.x
		visual_scale = s.y
		normal_scale = s.x * (0.195 / BASE_DISPLACEMENT_SCALE)
	parameters = []
	for i in TILE_LENGTHS.size():
		var cascade := WaveCascadeParameters.new()
		cascade.tile_length = Vector2(TILE_LENGTHS[i], TILE_LENGTHS[i])
		cascade.wind_speed = _eff_wind[i] if weather != null else wind_speed
		cascade.wind_direction = rad_to_deg(_eff_dir[i]) if weather != null else wind_direction_deg
		cascade.normal_scale = normal_scale
		cascade.k_min = WAVENUMBER_BANDS[i].x
		cascade.k_max = WAVENUMBER_BANDS[i].y
		cascade.spectrum_seed = SEEDS[i]
		cascade.displacement_scale = displacement_scale if i < PHYSICAL_CASCADES else visual_scale
		cascade.whitecap = foam_threshold
		cascade.foam_amount = foam_accumulation
		cascade.foam_decay = foam_decay
		parameters.append(cascade)

	generator = WaveGenerator.new()
	generator.map_size = MAP_SIZE
	add_child(generator)
	generator.init_gpu(TILE_LENGTHS.size())
	displacement_maps.texture_rd_rid = generator.descriptors[&"displacement_map"].rid
	normal_maps.texture_rd_rid = generator.descriptors[&"normal_map"].rid

	_material.set_shader_parameter("fft_displacement", displacement_maps)
	_material.set_shader_parameter("fft_normals", normal_maps)
	_material.set_shader_parameter("fft_tile_lengths", Vector3(TILE_LENGTHS[0], TILE_LENGTHS[1], TILE_LENGTHS[2]))
	_material.set_shader_parameter("fft_displacement_scales", Vector3(displacement_scale, displacement_scale, visual_scale))
	_material.set_shader_parameter("fft_normal_scales", Vector3(normal_scale, normal_scale, visual_normal_scale))
	_material.set_shader_parameter("fft_visual_limit", VISUAL_LIMIT)
	_material.set_shader_parameter("fft_foam_intensity", foam_intensity)
	for i in TILE_LENGTHS.size():
		_applied_wind[i] = parameters[i].wind_speed
		_applied_dir[i] = parameters[i].wind_direction
	WaterHeight.fft_enabled = true


func _raw_sigma(wind: float) -> Vector2:
	var t := RAW_SIGMA_TABLE
	if wind <= t[0].x:
		return Vector2(t[0].y, t[0].z)
	for i in range(1, t.size()):
		if wind <= t[i].x:
			var f := (wind - t[i - 1].x) / (t[i].x - t[i - 1].x)
			return Vector2(lerpf(t[i - 1].y, t[i].y, f), lerpf(t[i - 1].z, t[i].z, f))
	return Vector2(t[-1].y, t[-1].z)


# Returns (physical displacement scale, visual displacement scale) for the target Hs (= 4 sigma).
func _scales_for(wind: float, hs: float, visual_wind: float) -> Vector2:
	return Vector2(hs / (4.0 * _raw_sigma(wind).x), 0.17 * BASE_VISUAL_SIGMA / _raw_sigma(visual_wind).y)


## Upper bound of the combined physical surface height above the mean level.
func max_displacement() -> float:
	var sigma := _raw_sigma(_eff_wind[0]).x
	return displacement_scale * RAW_PEAK_HEIGHT * sigma / 2.569


func _apply_weather(delta: float) -> void:
	# Waves respond to the sustained wind (no gusts), each cascade with its own first-order lag.
	var sim_delta := delta * response_time_scale
	var snap := weather.manual_active and weather.manual_immediate
	var spectrum_wind := weather.sustained_wind_speed
	if weather.manual_active:
		# Supply a swell spectrum even when the tester sets local wind to zero.
		spectrum_wind = maxf(spectrum_wind, RAW_SIGMA_TABLE[0].x)
	for i in TILE_LENGTHS.size():
		var tau := maxf(response_times[i], 0.001) / 3.0
		var k := 1.0 if snap else 1.0 - exp(-sim_delta / tau)
		_eff_wind[i] = lerpf(_eff_wind[i], spectrum_wind, k)
		_eff_dir[i] = wrapf(_eff_dir[i] + angle_difference(_eff_dir[i], weather.wind_direction) * k, -PI, PI)
	_eff_hs = weather.significant_wave_height if snap else lerpf(_eff_hs, weather.significant_wave_height, 1.0 - exp(-sim_delta / (maxf(response_times[0], 0.001) / 3.0)))
	# Instantaneous wind is kept for consumers that react to it directly (spray).
	wind_speed = weather.wind_speed
	wind_direction_deg = rad_to_deg(weather.wind_direction)
	var s := _scales_for(_eff_wind[0], _eff_hs, _eff_wind[2])
	displacement_scale = s.x
	visual_scale = s.y * (smoothstep(0.0, 0.3, _eff_hs) if weather.manual_active else 1.0)
	normal_scale = s.x * (0.195 / BASE_DISPLACEMENT_SCALE)
	for i in parameters.size():
		var p := parameters[i]
		p.displacement_scale = displacement_scale if i < PHYSICAL_CASCADES else visual_scale
		p.normal_scale = normal_scale
		var dir_deg := rad_to_deg(_eff_dir[i])
		if absf(_eff_wind[i] - _applied_wind[i]) > WEATHER_WIND_EPSILON or absf(angle_difference(deg_to_rad(dir_deg), deg_to_rad(_applied_dir[i]))) > deg_to_rad(WEATHER_DIR_EPSILON):
			# Spectrum amplitude and direction change only; per-cascade time (phase) and seeds are untouched.
			p.wind_speed = _eff_wind[i]
			p.wind_direction = dir_deg
			_applied_wind[i] = _eff_wind[i]
			_applied_dir[i] = dir_deg
	_material.set_shader_parameter("fft_displacement_scales", Vector3(displacement_scale, displacement_scale, visual_scale))
	_material.set_shader_parameter("fft_normal_scales", Vector3(normal_scale, normal_scale, visual_normal_scale))
	_material.set_shader_parameter("fft_foam_intensity", foam_intensity * weather.foam_multiplier)


func _process(delta: float) -> void:
	if generator != null:
		if weather != null:
			_weather_wait += delta
			if _weather_wait >= 1.0 / WEATHER_HZ:
				var elapsed := _weather_wait
				_weather_wait = 0.0
				_apply_weather(elapsed)
		generator.update(delta, parameters)
		_readback_wait += delta
		if _readback == null and _readback_wait >= 1.0 / READBACK_HZ:
			_request_readback()


# Reads back the physical cascades together so CPU queries see one consistent timestamp.
func _request_readback() -> void:
	var device := RenderingServer.get_rendering_device()
	var rid: RID = generator.descriptors[&"displacement_map"].rid
	_readback_wait = 0.0
	_readback = Readback.new()
	_readback.source = weakref(self)
	_readback.scale = displacement_scale
	_readback.layers.resize(PHYSICAL_CASCADES)
	for layer in PHYSICAL_CASCADES:
		var err := device.texture_get_data_async(rid, layer, _receive_layer.bind(_readback, layer))
		if err != OK:
			_readback = null
			return


static func _receive_layer(data: PackedByteArray, request: Readback, layer: int) -> void:
	var ocean := request.source.get_ref() as FFTOcean
	if ocean == null or ocean._readback != request:
		return
	request.layers[layer] = data
	request.pending -= 1
	if request.pending > 0:
		return
	ocean._readback = null
	ocean.last_latency_msec = (Time.get_ticks_usec() - request.started) / 1000.0
	ocean.last_latency_frames = Engine.get_process_frames() - request.frame
	ocean.snapshot_count += 1
	WaterHeight.set_fft_snapshot(request.layers, MAP_SIZE,
			PackedFloat32Array([TILE_LENGTHS[0], TILE_LENGTHS[1]]),
			PackedFloat32Array([request.scale, request.scale]))
	# Render FFT only once physics has data for it, so both start together.
	ocean._material.set_shader_parameter("use_fft", true)


func stop() -> void:
	_readback = null
	WaterHeight.clear_fft()
	if _material != null:
		_material.set_shader_parameter("use_fft", false)
		_material.set_shader_parameter("fft_displacement", null)
		_material.set_shader_parameter("fft_normals", null)
	# The texture wrappers must release the RIDs before the generator frees them.
	displacement_maps.texture_rd_rid = RID()
	normal_maps.texture_rd_rid = RID()
	if generator != null:
		generator.free()
		generator = null
	_material = null


func _exit_tree() -> void:
	stop()
