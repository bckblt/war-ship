class_name WaterHeight
extends RefCounted

# CPU mirror of shaders/g_wave.gdshader. The shader adds a small detail noise
# (about 2.5 cm) that is ignored here.

const MAX_INVERSE_STEPS := 12
const INVERSE_TOLERANCE_SQUARED := 1.0e-8

static var _settings: OceanSettings = preload("res://water_ext/resources/ocean_settings.tres")
static var _noise: Image

# --- FFT snapshot, shared by every query. Set by FFTOcean from async readback. ---
const FFT_MAX_AGE_MSEC := 250 # Only reports staleness; the last snapshot keeps being used.
static var fft_enabled := false
static var fft_data: Array[PackedByteArray] = [] # Per physical cascade: RGBAH texels (x, y, z displacement)
static var fft_size := 256
static var fft_tiles := PackedFloat32Array() # Tile length (m) of each physical cascade
static var fft_scales := PackedFloat32Array() # Displacement scale of each physical cascade
static var fft_stamp_msec := -1


# Only the physical cascades are mirrored; the visual-only cascade is capped at 2.5 cm.
static func set_fft_snapshot(data: Array[PackedByteArray], size: int, tiles: PackedFloat32Array, scales: PackedFloat32Array) -> void:
	fft_data = data
	fft_size = size
	fft_tiles = tiles
	fft_scales = scales
	fft_stamp_msec = Time.get_ticks_msec()


static func clear_fft() -> void:
	fft_enabled = false
	fft_data = []
	fft_stamp_msec = -1


static func fft_has_snapshot() -> bool:
	return fft_stamp_msec >= 0 and not fft_data.is_empty() and fft_data[0].size() >= fft_size * fft_size * 8


static func fft_is_fresh() -> bool:
	return fft_has_snapshot() and Time.get_ticks_msec() - fft_stamp_msec <= FFT_MAX_AGE_MSEC


# Mirrors the shader: VERTEX.xz += displacement(VERTEX.xz / tile) * scale per cascade, bilinear and wrapped.
static func fft_displacement(data: Array[PackedByteArray], xz: Vector2) -> Vector3:
	var n := fft_size
	var total := Vector3.ZERO
	for layer in data.size():
		var bytes := data[layer]
		var fx := xz.x / fft_tiles[layer] * n - 0.5
		var fy := xz.y / fft_tiles[layer] * n - 0.5
		var x0 := floori(fx)
		var y0 := floori(fy)
		var tx := fx - x0
		var ty := fy - y0
		var xa := posmod(x0, n)
		var xb := posmod(x0 + 1, n)
		var ya := posmod(y0, n)
		var yb := posmod(y0 + 1, n)
		var o00 := (ya * n + xa) * 8
		var o10 := (ya * n + xb) * 8
		var o01 := (yb * n + xa) * 8
		var o11 := (yb * n + xb) * 8
		var result := Vector3.ZERO
		for c in 3:
			var k := c * 2
			var top := lerpf(bytes.decode_half(o00 + k), bytes.decode_half(o10 + k), tx)
			var bottom := lerpf(bytes.decode_half(o01 + k), bytes.decode_half(o11 + k), tx)
			result[c] = lerpf(top, bottom, ty)
		total += result * fft_scales[layer]
	return total


static func fft_height(data: Array[PackedByteArray], world_xz: Vector2) -> float:
	var source := world_xz
	for _step in range(MAX_INVERSE_STEPS):
		var d := fft_displacement(data, source)
		var next := world_xz - Vector2(d.x, d.z)
		var moved := next.distance_squared_to(source)
		source = next
		if moved <= INVERSE_TOLERANCE_SQUARED:
			break
	return fft_displacement(data, source).y


# Height of the surface above the ocean's rest level at the given world XZ.
static func get_height(world_xz: Vector2, time: float) -> float:
	# While FFT is active a late snapshot is held rather than switching to Gerstner,
	# which would be an abrupt jump. Gerstner is used only before the first snapshot.
	if fft_enabled and fft_has_snapshot():
		return fft_height(fft_data, world_xz)
	return gerstner_height(world_xz, time)


# Gerstner path, also the fallback before the first FFT snapshot arrives.
static func gerstner_height(world_xz: Vector2, time: float) -> float:
	_ensure_noise()
	if _noise == null:
		return 0.0
	var source_xz := world_xz
	for _step in range(MAX_INVERSE_STEPS):
		var next_source := world_xz - _wave(source_xz, time, false).xz_part
		var moved := next_source.distance_squared_to(source_xz)
		source_xz = next_source
		if moved <= INVERSE_TOLERANCE_SQUARED:
			break
	return _wave(source_xz, time, true).height


static func _ensure_noise() -> void:
	if _noise != null:
		return
	var texture := _settings.amplitude_noise_texture
	var image := texture.get_image()
	if image == null:
		var noise := texture.noise as FastNoiseLite
		if noise == null:
			return
		image = noise.get_seamless_image(texture.width, texture.height, texture.invert, false, texture.seamless_blend_skirt, texture.normalize)
	_noise = image


class WaveSample:
	var height := 0.0
	var xz_part := Vector2.ZERO


static func _wave(pos: Vector2, time: float, need_height: bool) -> WaveSample:
	var result := WaveSample.new()
	var amplitude_noise := _sample_noise(pos / _settings.disp_noise_uv)
	var amplitude_scale := smoothstep(_settings.smoothstep_low, _settings.smoothstep_high, amplitude_noise) * _settings.amplitude_effect + 1.0 - _settings.amplitude_effect
	var warp_offset := Vector2.ONE * time * _settings.warp_speed
	var warp := Vector2(
		_sample_noise(pos / _settings.warp_uv_x + warp_offset),
		_sample_noise(pos / _settings.warp_uv_y + warp_offset)
	)
	var warped_pos := pos + (warp * 2.0 - Vector2.ONE) * _settings.warp_strength
	for wave in _settings.waves:
		if wave == null:
			continue
		var angle := deg_to_rad(wave.angle)
		var direction := Vector2(-sin(angle), cos(angle)).normalized()
		var phase := (time * wave.speed + direction.dot(warped_pos)) * TAU / wave.wavelength
		result.xz_part += direction * cos(phase) * wave.steepness
		if need_height:
			result.height += sin(phase) * wave.amplitude * amplitude_scale
	return result


# Bilinear lookup with wrapping, matching the shader's linear + repeat sampler.
static func _sample_noise(uv: Vector2) -> float:
	var size := _noise.get_size()
	var x := uv.x * size.x - 0.5
	var y := uv.y * size.y - 0.5
	var x0 := floori(x)
	var y0 := floori(y)
	var fx := x - x0
	var fy := y - y0
	var c00 := _noise.get_pixel(posmod(x0, size.x), posmod(y0, size.y)).r
	var c10 := _noise.get_pixel(posmod(x0 + 1, size.x), posmod(y0, size.y)).r
	var c01 := _noise.get_pixel(posmod(x0, size.x), posmod(y0 + 1, size.y)).r
	var c11 := _noise.get_pixel(posmod(x0 + 1, size.x), posmod(y0 + 1, size.y)).r
	return lerpf(lerpf(c00, c10, fx), lerpf(c01, c11, fx), fy)
