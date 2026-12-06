class_name WeatherSpectrum
extends WaveSpectrum
## A weather history of fixed, seeded JONSWAP spectra sampled on the ocean clock.

const TRANSITION_S := 120.0
const TURN_RATE_RAD_S := 0.5 * PI / 180.0

class Conditions:
	# Wind speed (m/s), significant wave height (m), nominal peak period (s).
	var sea: Vector3
	var heading_rad: float

class WindTransition:
	var start_s: float
	var initial: Conditions
	var target_speed: float
	var turn_rad: float
	var turn_duration_s := TRANSITION_S

class Swell:
	var start_s: float
	var waves: WaveSpectrum
	var heading_rad: float
	var weather_seed: int

var _wind: Array[WindTransition] = []
var _swells: Array[Swell] = []
var _published_time_s := 0.0
var _weather_seed: int


func _init(state: SeaState) -> void:
	super(state)
	_weather_seed = state.seed
	var initial := Conditions.new()
	initial.sea = Vector3(state.wind_speed_m_s, state.significant_wave_height_m, state.peak_period_s)
	initial.heading_rad = atan2(state.wind_direction.x, state.wind_direction.z)
	var steady := WindTransition.new()
	steady.initial = initial
	steady.target_speed = initial.sea.x
	_wind.append(steady)
	_set_swell(0.0, initial.sea, initial.heading_rad)


func _set_swell(time_s: float, target: Vector3, heading_rad: float) -> void:
	while _swells.size() > 1 and _swells.back().start_s >= time_s:
		_swells.pop_back()
	if not _swells.is_empty():
		var last: Swell = _swells.back()
		var sea := last.waves.sea_state
		if (last.weather_seed == _weather_seed and sea.significant_wave_height_m == target.y
				and sea.peak_period_s == target.z and is_zero_approx(angle_difference(last.heading_rad, heading_rad))):
			return
	var state := SeaState.new()
	# Distinct, repeatable realizations avoid coherent doubling when revisiting a preset.
	state.seed = _weather_seed if _swells.is_empty() else hash([_weather_seed, _swells.size()])
	state.significant_wave_height_m = target.y
	state.peak_period_s = target.z
	state.wind_speed_m_s = target.x
	state.wind_direction = Vector3(sin(heading_rad), 0.0, cos(heading_rad))
	var swell := Swell.new()
	swell.start_s = time_s
	swell.waves = WaveSpectrum.new(state)
	swell.heading_rad = heading_rad
	swell.weather_seed = _weather_seed
	_swells.append(swell)


func _weights_at(time_s: float) -> Dictionary[WaveSpectrum, float]:
	var weights: Dictionary[WaveSpectrum, float] = {}
	var outgoing := 1.0
	# Each command fades the entire still-evolving outgoing field. Its older
	# envelopes and phase velocities therefore survive an interruption.
	for i in range(_swells.size() - 1, -1, -1):
		var swell := _swells[i]
		var elapsed := time_s - swell.start_s
		if i == 0 or elapsed >= TRANSITION_S:
			weights[swell.waves] = outgoing
			break
		if elapsed > 0.0:
			var angle := 0.5 * PI * smoothstep(0.0, TRANSITION_S, elapsed)
			weights[swell.waves] = outgoing * sin(angle)
			outgoing *= cos(angle)
	return weights


func conditions_at(time_s: float) -> Conditions:
	var i := _wind.size() - 1
	while i > 0 and _wind[i].start_s > time_s:
		i -= 1
	var wind := _wind[i]
	var elapsed := time_s - wind.start_s
	var result := Conditions.new()
	result.heading_rad = wind.initial.heading_rad + wind.turn_rad * smoothstep(0.0, wind.turn_duration_s, elapsed)
	var speed := lerpf(wind.initial.sea.x, wind.target_speed, smoothstep(0.0, TRANSITION_S, elapsed))
	var height_squared := 0.0
	var peak_frequency := 0.0
	var weights := _weights_at(time_s)
	for waves in weights:
		var state := waves.sea_state
		var power := weights[waves] * weights[waves]
		height_squared += power * state.significant_wave_height_m * state.significant_wave_height_m
		peak_frequency += power / state.peak_period_s
	result.sea = Vector3(speed, sqrt(height_squared), 1.0 / peak_frequency)
	return result


func transition_to(time_s: float, target: Vector3, heading_rad: float) -> void:
	var initial := conditions_at(time_s)
	while _wind.size() > 1 and _wind.back().start_s >= time_s:
		_wind.pop_back()
	var turn := WindTransition.new()
	turn.start_s = time_s
	turn.initial = initial
	turn.target_speed = target.x
	turn.turn_rad = angle_difference(initial.heading_rad, heading_rad)
	# Smoothstep's peak derivative is 1.5. Large turns continue after the sea blend.
	turn.turn_duration_s = maxf(TRANSITION_S, 1.5 * absf(turn.turn_rad) / TURN_RATE_RAD_S)
	_wind.append(turn)

	_set_swell(time_s, target, heading_rad)
	_invalidate()


func publish(time_s: float) -> void:
	if _published_time_s != time_s:
		_dirty = true
	_published_time_s = time_s
	var conditions := conditions_at(time_s)
	var direction := Vector3(sin(conditions.heading_rad), 0.0, cos(conditions.heading_rad))
	var sea := conditions.sea
	if (sea_state.wind_speed_m_s == sea.x and sea_state.significant_wave_height_m == sea.y
			and sea_state.peak_period_s == sea.z and sea_state.wind_direction == direction):
		return
	# Subscribers receive one complete set of conditions at this clock time.
	var was_blocked := sea_state.is_blocking_signals()
	sea_state.set_block_signals(true)
	sea_state.wind_speed_m_s = sea.x
	sea_state.significant_wave_height_m = sea.y
	sea_state.peak_period_s = sea.z
	sea_state.wind_direction = direction
	sea_state.set_block_signals(was_blocked)
	sea_state.emit_changed()


func _invalidate() -> void:
	if sea_state != null and not _swells.is_empty() and sea_state.seed != _weather_seed:
		_weather_seed = sea_state.seed
		while _swells.size() > 1 and _swells.back().start_s > _published_time_s:
			_swells.pop_back()
		var last: Swell = _swells.back()
		var state := last.waves.sea_state
		var target := Vector3(state.wind_speed_m_s, state.significant_wave_height_m, state.peak_period_s)
		_set_swell(_published_time_s, target, last.heading_rad)
	super()


func _rebuild() -> void:
	# Preserve the public component API at the most recently published tick.
	var frame := get_snapshot(_published_time_s)
	_components = []
	for i in range(frame.coefficients.size()):
		var packed := frame.coefficients[i]
		var wave := Component.new()
		wave.wave_vector_xz = Vector2(packed.x, packed.y)
		wave.omega_rad_s = packed.z
		wave.amplitude_m = packed.w
		wave.phase_rad = wrapf(frame.phase_offsets_rad[i] + packed.z * _published_time_s, 0.0, TAU)
		_components.append(wave)


func get_snapshot(simulation_time: float) -> Snapshot:
	if _snapshot != null and _snapshot.simulation_time_s == simulation_time:
		return _snapshot
	var weights := _weights_at(simulation_time)
	var spectra := weights.keys()
	if spectra.size() == 1:
		_snapshot = spectra[0].get_snapshot(simulation_time)
		return _snapshot
	# Keep outgoing components in their original order as new ones fade in.
	spectra.reverse()
	var blended := Snapshot.new()
	blended.simulation_time_s = simulation_time
	for waves: WaveSpectrum in spectra:
		var frame := waves.get_snapshot(simulation_time)
		var gain := weights[waves]
		for wave in frame.coefficients:
			wave.w *= gain
			blended.coefficients.append(wave)
		blended.phase_offsets_rad.append_array(frame.phase_offsets_rad)
	_snapshot = blended
	return blended
