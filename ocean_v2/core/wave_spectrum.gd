class_name WaveSpectrum
extends RefCounted
## A discrete JONSWAP spectrum for one sea state.

signal changed

const BIN_COUNT := 32
const MIN_PEAK_RATIO := 0.5
const MAX_PEAK_RATIO := 3.0
const GAMMA := 3.3
const DIRECTION_SPREAD_RAD := 35.0 * PI / 180.0

class Component:
	var amplitude_m: float
	var wave_vector_xz: Vector2  ## Propagation direction times wave number (rad/m).
	var omega_rad_s: float
	var phase_rad: float

## Both evaluators read these buffers in wave order. A snapshot stays valid
## when the clock advances or the spectrum is rebuilt.
class Snapshot:
	var simulation_time_s: float
	var coefficients: PackedVector4Array  ## (k_x, k_z, omega, amplitude), in SI units.
	var phase_offsets_rad: PackedFloat32Array

	## All crests can coincide. Include the same rounding margin for culling and camera clearance.
	func displacement_bound_m() -> float:
		var bound := 0.0
		for wave in coefficients:
			bound += absf(wave.w)
		return bound + maxf(0.01, bound * 1.0e-5)

var _components: Array[Component] = []
var _coefficients := PackedVector4Array()
var _snapshot: Snapshot
var _dirty := true

var sea_state: SeaState:
	set(value):
		if sea_state == value:
			return
		if sea_state != null:
			sea_state.changed.disconnect(_invalidate)
		sea_state = value
		if sea_state != null:
			sea_state.changed.connect(_invalidate)
		_invalidate()


func _init(initial_state: SeaState) -> void:
	sea_state = initial_state


## The spectrum owns the returned components. Callers should treat them as read-only.
func get_components() -> Array[Component]:
	if _dirty:
		_rebuild()
		_dirty = false
	return _components


func get_snapshot(simulation_time: float) -> Snapshot:
	if _snapshot != null and _snapshot.simulation_time_s == simulation_time:
		return _snapshot
	var components := get_components()
	var snapshot := Snapshot.new()
	snapshot.simulation_time_s = simulation_time
	snapshot.coefficients = _coefficients
	snapshot.phase_offsets_rad.resize(components.size())
	for i in range(components.size()):
		# Reduce phi - omega*t in double precision before sharing it with the GPU.
		var phase := components[i].phase_rad - _coefficients[i].z * simulation_time
		snapshot.phase_offsets_rad[i] = wrapf(phase, -PI, PI)
	_snapshot = snapshot
	return snapshot


func _invalidate() -> void:
	_dirty = true
	_snapshot = null
	changed.emit()


func _rebuild() -> void:
	_components.clear()
	_coefficients = PackedVector4Array()
	if sea_state == null or sea_state.peak_period_s <= 0.0:
		return

	var rng := RandomNumberGenerator.new()
	rng.seed = sea_state.seed
	var wind := Vector2(sea_state.wind_direction.x, sea_state.wind_direction.z)
	var downwind := Vector2(0.0, 1.0) if wind == Vector2.ZERO else wind.normalized()
	var peak_omega := TAU / sea_state.peak_period_s
	var bin_ratio := pow(MAX_PEAK_RATIO / MIN_PEAK_RATIO, 1.0 / BIN_COUNT)
	var lower := MIN_PEAK_RATIO
	var total_weight := 0.0
	for i in range(BIN_COUNT):
		var upper := lower * bin_ratio
		var center := sqrt(lower * upper)
		var weight := _jonswap_shape(center) * (upper - lower)
		var wave := Component.new()
		wave.omega_rad_s = peak_omega * center
		# Deep water: k = omega^2 / g = 2*pi / wavelength.
		var k := wave.omega_rad_s * wave.omega_rad_s / SeaState.GRAVITY_M_S2
		var angle := rng.randf_range(-DIRECTION_SPREAD_RAD, DIRECTION_SPREAD_RAD)
		wave.wave_vector_xz = downwind.rotated(angle) * k
		wave.phase_rad = rng.randf_range(0.0, TAU)
		wave.amplitude_m = sqrt(2.0 * weight)
		_components.append(wave)
		total_weight += weight
		lower = upper

	var target_rms_m := maxf(sea_state.significant_wave_height_m, 0.0) / 4.0
	var scale_m := target_rms_m / sqrt(total_weight)
	for wave in _components:
		wave.amplitude_m *= scale_m
		var k := wave.wave_vector_xz
		_coefficients.append(Vector4(k.x, k.y, wave.omega_rad_s, wave.amplitude_m))


## Density in relative frequency r = omega / peak_omega. Factors common to
## all bins cancel when the discrete variance is normalized to (Hs / 4)^2.
func _jonswap_shape(r: float) -> float:
	var sigma := 0.07 if r <= 1.0 else 0.09
	var offset := (r - 1.0) / sigma
	var peak_exponent := exp(-0.5 * offset * offset)
	return pow(r, -5.0) * exp(-1.25 * pow(r, -4.0)) * pow(GAMMA, peak_exponent)
