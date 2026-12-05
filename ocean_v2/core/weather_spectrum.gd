class_name WeatherSpectrum
extends WaveSpectrum
## A single seeded JONSWAP realization whose height, frequency and heading evolve.

const TRANSITION_S := 120.0
const TURN_RATE_RAD_S := 0.5 * PI / 180.0
const REFERENCE_PERIOD_S := 7.0
const REFERENCE_HEIGHT_M := 1.5

class Conditions:
	# Wind speed (m/s), significant wave height (m), peak period (s).
	var sea: Vector3
	var heading_rad: float
	var frequency_scale: float
	var reference_time_s: float

class Transition:
	var start_s: float
	var initial: Conditions
	var target: Vector3
	var turn_rad: float
	var turn_duration_s: float

	func at(time_s: float) -> Conditions:
		var elapsed := time_s - start_s
		var u := clampf(elapsed / TRANSITION_S, 0.0, 1.0)
		var blend := smoothstep(0.0, 1.0, u)
		var result := Conditions.new()
		result.sea = target if u == 1.0 else initial.sea.lerp(target, blend)
		var target_rate := REFERENCE_PERIOD_S / target.z
		result.frequency_scale = lerpf(initial.frequency_scale, target_rate, blend)
		result.sea.z = REFERENCE_PERIOD_S / result.frequency_scale
		result.heading_rad = initial.heading_rad + turn_rad * smoothstep(0.0, turn_duration_s, elapsed)
		# Integral of 3u² - 2u³. Phase advances with the changing frequency,
		# independently of tick size and of how long the clock has been running.
		var integral := u * u * u * (1.0 - 0.5 * u)
		result.reference_time_s = initial.reference_time_s + initial.frequency_scale * minf(elapsed, TRANSITION_S)
		result.reference_time_s += (target_rate - initial.frequency_scale) * TRANSITION_S * integral
		result.reference_time_s += target_rate * maxf(elapsed - TRANSITION_S, 0.0)
		return result

var _reference := WaveSpectrum.new(SeaState.new())
var _transitions: Array[Transition] = []
var _weather_snapshot: Snapshot
var _scaled_coefficients := PackedVector4Array()
var _coefficient_conditions: Conditions
var _published_time_s := 0.0


func _init(state: SeaState) -> void:
	super(state)
	_reference.sea_state.significant_wave_height_m = REFERENCE_HEIGHT_M
	_reference.sea_state.peak_period_s = REFERENCE_PERIOD_S
	_reference.sea_state.wind_direction = Vector3.BACK
	_reference.sea_state.seed = state.seed
	var initial := Conditions.new()
	initial.sea = Vector3(state.wind_speed_m_s, state.significant_wave_height_m, state.peak_period_s)
	initial.heading_rad = atan2(state.wind_direction.x, state.wind_direction.z)
	initial.frequency_scale = REFERENCE_PERIOD_S / state.peak_period_s
	var steady := Transition.new()
	steady.initial = initial
	steady.target = initial.sea
	steady.turn_duration_s = TRANSITION_S
	_transitions.append(steady)


func conditions_at(time_s: float) -> Conditions:
	# Usually the newest command applies. Keep earlier commands for explicit-time samples.
	var i := _transitions.size() - 1
	while i > 0 and _transitions[i].start_s > time_s:
		i -= 1
	return _transitions[i].at(time_s)


func transition_to(time_s: float, target: Vector3, heading_rad: float) -> void:
	var transition := Transition.new()
	transition.start_s = time_s
	transition.initial = conditions_at(time_s)
	transition.target = target
	transition.turn_rad = angle_difference(transition.initial.heading_rad, heading_rad)
	# Smoothstep's peak derivative is 1.5. Large turns continue after the sea blend.
	transition.turn_duration_s = maxf(TRANSITION_S, 1.5 * absf(transition.turn_rad) / TURN_RATE_RAD_S)
	while _transitions.size() > 1 and _transitions.back().start_s >= time_s:
		_transitions.pop_back()
	_transitions.append(transition)
	_weather_snapshot = null


func publish(time_s: float) -> void:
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


func _rebuild() -> void:
	# Keep the component API equivalent to the snapshot at the published tick,
	# including the time-zero phase intercept for its instantaneous frequency.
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
	if _reference.sea_state.seed != sea_state.seed:
		_reference.sea_state.seed = sea_state.seed
		_coefficient_conditions = null
		_weather_snapshot = null
	if _weather_snapshot != null and _weather_snapshot.simulation_time_s == simulation_time:
		return _weather_snapshot
	var conditions := conditions_at(simulation_time)
	var reference_frame := _reference.get_snapshot(conditions.reference_time_s)
	if (_coefficient_conditions == null or conditions.sea.y != _coefficient_conditions.sea.y
			or conditions.frequency_scale != _coefficient_conditions.frequency_scale
			or conditions.heading_rad != _coefficient_conditions.heading_rad):
		# Fixed relative frequency bins keep their JONSWAP weights and random
		# identities. Deep-water k scales with omega², amplitude scales with Hs.
		_scaled_coefficients = PackedVector4Array()
		var amplitude_scale := conditions.sea.y / REFERENCE_HEIGHT_M
		var wave_number_scale := conditions.frequency_scale * conditions.frequency_scale
		for wave in reference_frame.coefficients:
			var k := Vector2(wave.x, wave.y).rotated(-conditions.heading_rad) * wave_number_scale
			_scaled_coefficients.append(Vector4(k.x, k.y, wave.z * conditions.frequency_scale,
					wave.w * amplitude_scale))
		_coefficient_conditions = conditions
	_weather_snapshot = Snapshot.new()
	_weather_snapshot.simulation_time_s = simulation_time
	_weather_snapshot.coefficients = _scaled_coefficients
	_weather_snapshot.phase_offsets_rad = reference_frame.phase_offsets_rad
	return _weather_snapshot
