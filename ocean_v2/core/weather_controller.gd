class_name WeatherController
extends Node
## Manually commanded ocean weather. Headings point downwind in world XZ.

signal clock_changed(source: OceanClock)

enum Preset { CALM, LIGHT, NORMAL, ROUGH, STORM }

## Wind speed (m/s), significant wave height (m), peak period (s).
const PRESETS := {
	Preset.CALM: Vector3(3.0, 0.3, 3.0),
	Preset.LIGHT: Vector3(6.0, 0.8, 5.0),
	Preset.NORMAL: Vector3(10.0, 1.5, 7.0),
	Preset.ROUGH: Vector3(15.0, 3.0, 9.0),
	Preset.STORM: Vector3(22.0, 5.0, 11.0),
}

@export var initial_preset: Preset = Preset.NORMAL
## Initial seed shared by the wave realization and this controller's heading RNG.
@export var weather_seed: int = 42
@export var clock: OceanClock:
	set(value):
		if clock == value:
			return
		if is_instance_valid(clock):
			clock.time_changed.disconnect(_publish)
		clock = value
		_sampler = null
		if clock != null:
			clock.time_changed.connect(_publish)
			if _spectrum != null:
				_publish(clock.simulation_time_s)
		clock_changed.emit(clock)

var spectrum: WeatherSpectrum:
	get:
		_initialize()
		return _spectrum

## CPU surface queries for this ocean, using the same spectrum and clock as its clipmap.
var sampler: WaveSampler:
	get:
		if _sampler == null:
			_sampler = WaveSampler.new(spectrum, clock)
		return _sampler

## Air velocity relative to the world, in m/s.
var true_wind_velocity_m_s: Vector3:
	get:
		var state := spectrum.sea_state
		return state.wind_direction * state.wind_speed_m_s

var _spectrum: WeatherSpectrum
var _sampler: WaveSampler
var _rng := RandomNumberGenerator.new()
var _target: Vector3
var _target_heading := 0.0


func _ready() -> void:
	_initialize()
	if clock == null:
		push_error("WeatherController requires an OceanClock.")
	else:
		_publish(clock.simulation_time_s)


func _initialize() -> void:
	if _spectrum != null:
		return
	_rng.seed = weather_seed
	_target = PRESETS[initial_preset]
	var state := SeaState.new()
	state.seed = weather_seed
	state.wind_speed_m_s = _target.x
	state.significant_wave_height_m = _target.y
	state.peak_period_s = _target.z
	_spectrum = WeatherSpectrum.new(state)


## Omit the heading for a seeded turn when changing sea presets. An explicit
## horizontal direction sets a repeatable destination independently of the RNG.
func set_preset(preset: Preset, downwind: Vector3 = Vector3.ZERO) -> void:
	_initialize()
	var target: Vector3 = PRESETS[preset]
	var heading := _target_heading
	if downwind.x != 0.0 or downwind.z != 0.0:
		heading = atan2(downwind.x, downwind.z)
	elif target != _target:
		var max_turn := WeatherSpectrum.TURN_RATE_RAD_S * WeatherSpectrum.TRANSITION_S / 1.5
		heading += _rng.randf_range(-max_turn, max_turn)
	_set_target(target, heading)


## Change the true wind independently of the target swell. A zero vector requests still air.
func set_wind_velocity(velocity_m_s: Vector3) -> void:
	_initialize()
	var horizontal := Vector2(velocity_m_s.x, velocity_m_s.z)
	var target := _target
	target.x = horizontal.length()
	var heading := _target_heading if horizontal == Vector2.ZERO else atan2(horizontal.x, horizontal.y)
	_set_target(target, heading)


func _set_target(target: Vector3, heading: float) -> void:
	if target == _target and is_zero_approx(angle_difference(_target_heading, heading)):
		return
	_target = target
	_target_heading = heading
	var time_s := clock.simulation_time_s if clock != null else 0.0
	_spectrum.transition_to(time_s, target, heading)
	_publish(time_s)


func _publish(time_s: float) -> void:
	spectrum.publish(time_s)
