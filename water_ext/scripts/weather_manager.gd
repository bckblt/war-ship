class_name WeatherManager
extends Node
## Shared weather state: wind, Hs, foam and spray multipliers. Consumed by FFTOcean and SeaSpray.

signal weather_changed
signal preset_changed(preset: Preset)

enum Preset { CALM, LIGHT, NORMAL, ROUGH, STORM }

const PRESETS := {
	Preset.CALM: {"wind_speed": 3.0, "hs": 0.3, "foam": 0.15, "spray": 0.0, "fog": 0.8, "sky": 1.05, "sun": 1.05, "rain": 0.0},
	Preset.LIGHT: {"wind_speed": 6.0, "hs": 0.8, "foam": 0.5, "spray": 0.4, "fog": 0.9, "sky": 1.0, "sun": 1.0, "rain": 0.0},
	Preset.NORMAL: {"wind_speed": 10.0, "hs": 2.0, "foam": 1.0, "spray": 1.0, "fog": 1, "sky": 1, "sun": 1, "rain": 0.0},
	Preset.ROUGH: {"wind_speed": 16.0, "hs": 3.5, "foam": 1.4, "spray": 1.8, "fog": 1.8, "sky": 0.7, "sun": 0.6, "rain": 0.5},
	Preset.STORM: {"wind_speed": 24.0, "hs": 5.0, "foam": 1.8, "spray": 2.5, "fog": 3.5, "sky": 0.45, "sun": 0.25, "rain": 1.0},
}

const ATMOSPHERE := {"fog": "fog_multiplier", "sky": "sky_multiplier", "sun": "sun_multiplier", "rain": "rain_amount"}

@export var preset: Preset = Preset.NORMAL:
	get:
		return _preset
	set(value):
		set_preset(value)
@export var transition_duration := 120.0
@export_range(0.0, 360.0, 0.1, "degrees") var target_wind_direction_deg := 0.0:
	set(value):
		target_wind_direction_deg = value
		_target_dir = deg_to_rad(value)

@export_group("Procedural wind")
@export var procedural_wind_enabled := true
@export var wind_seed := 1:
	set(value):
		wind_seed = value
		_reset_wind_noise()
## Fractional speed variation around the preset value (0.15 = about +-15 %).
@export_range(0.0, 0.5, 0.01) var wind_variation_strength := 0.15
## Period (s) of the dominant slow speed variation.
@export_range(20.0, 600.0, 1.0) var wind_variation_period := 120.0
## Maximum prevailing-direction offset (degrees) from the preset direction, blended from Normal to Storm wind.
@export_range(0.0, 90.0, 0.5) var direction_range_normal_deg := 10.0
@export_range(0.0, 90.0, 0.5) var direction_range_storm_deg := 25.0
## Limit on the final wind direction change rate (degrees per second).
@export_range(0.01, 10.0, 0.01) var direction_rate_normal_deg_s := 0.3
@export_range(0.01, 10.0, 0.01) var direction_rate_storm_deg_s := 1.0
@export var gusts_enabled := true
## Scales the 15-40 % gust speed increase.
@export_range(0.0, 2.0, 0.05) var gust_strength := 1.0
## Length (s) of the slots that each hold at most one gust.
@export_range(15.0, 300.0, 1.0) var gust_interval := 40.0
@export_range(0.0, 1.0, 0.05) var gust_probability := 0.6
@export_group("Automatic weather")
## Seeded Markov weather cycle; manual set_preset() still works and restarts the current duration.
@export var automatic_weather_enabled := false
@export var cycle_seed := 1
@export_range(1.0, 120.0, 0.5) var cycle_min_minutes := 10.0
@export_range(1.0, 180.0, 0.5) var cycle_max_minutes := 30.0
## Per current preset (Calm..Storm): Vector3(move to lower neighbour, stay, move to higher neighbour). Invalid edges are ignored.
@export var cycle_transitions: Array[Vector3] = [
	Vector3(0.0, 0.35, 0.65),
	Vector3(0.25, 0.30, 0.45),
	Vector3(0.40, 0.25, 0.35),
	Vector3(0.65, 0.25, 0.10),
	Vector3(0.80, 0.20, 0.0),
]
@export_group("Regional wind")
@export var regional_wind_enabled := true
@export_range(200.0, 20000.0, 10.0) var regional_scale := 2000.0
@export_range(0.0, 0.5, 0.01) var regional_speed_variation := 0.15
@export_range(0.0, 45.0, 0.5, "degrees") var regional_direction_variation_deg := 15.0
## Seconds for the regional field to evolve through one noise unit; keeps temporal change slow.
@export_range(60.0, 3600.0, 10.0) var regional_evolution_period := 900.0
@export_group("")

const PROCEDURAL_FADE_TIME := 10.0
const DIRECTION_INTERVAL_MIN := 180.0 # s
const DIRECTION_INTERVAL_MAX := 480.0
const GUST_DURATION_MIN := 3.0
const GUST_DURATION_MAX := 12.0
const GUST_INCREASE_MIN := 0.15
const GUST_INCREASE_MAX := 0.40

## Deterministic simulation clock (s); advanced only by frame delta.
var simulation_time := 0.0
## Debug-only direction override (see set_wind_from_bearing); natural wind resumes when cleared.
var wind_override_enabled := false
var wind_override_angle := 0.0

## Current output (preset blend plus procedural variation).
var wind_speed := 10.0
var wind_direction := 0.0 # radians, XZ plane angle
## Preset blend without procedural variation.
## Output speed without gusts; what the waves respond to.
var sustained_wind_speed := 10.0
var base_wind_speed := 10.0
var base_wind_direction := 0.0
var significant_wave_height := 2.0
var foam_multiplier := 1.0
var spray_multiplier := 1.0
## Atmosphere factors relative to the scene's authored values (rain_amount is 0..1).
var fog_multiplier := 1.0
var sky_multiplier := 1.0
var sun_multiplier := 1.0
var rain_amount := 0.0

# A debug session owns the targets until Auto restores the previous procedural state.
var _manual_restore := {}
var manual_immediate := false
var manual_active: bool:
	get: return not _manual_restore.is_empty()
var target_speed: float:
	get: return _target.wind_speed
var target_hs: float:
	get: return _target.hs

var _preset: Preset = Preset.NORMAL
var _cycle_index := 0
var _region_speed: FastNoiseLite
var _region_dir: FastNoiseLite
var _cycle_next := -1.0
var _from := {}
var _target := {"wind_speed": 10.0, "hs": 2.0, "foam": 1.0, "spray": 1.0}
var _from_dir := 0.0
var _target_dir := 0.0
var _elapsed := 0.0
var _transitioning := false
var _noise := FastNoiseLite.new()
var _blend := 0.0
var _composed_blend := 0.0
var _segment := 0
var _segment_start := 0.0
var _seg_len := -1.0
var _seg_a := 0.0
var _seg_b := 0.0
var _gust_slot := -1
var _gust_start := 0.0
var _gust_duration := 0.0
var _gust_amount := 0.0


func _ready() -> void:
	_target_dir = deg_to_rad(target_wind_direction_deg)
	base_wind_direction = _target_dir
	_reset_wind_noise()
	_blend = 1.0 if procedural_wind_enabled else 0.0
	_target = PRESETS[_preset].duplicate()
	_apply_immediate(_target)


func get_wind_vector() -> Vector2:
	return Vector2.from_angle(wind_direction) * wind_speed


## World-space wind velocity (m/s) at a world XZ position: global wind plus smooth seeded regional variation.
func get_wind_velocity(xz: Vector2) -> Vector2:
	if not regional_wind_enabled:
		return get_wind_vector()
	var p := Vector3(xz.x / regional_scale, xz.y / regional_scale, simulation_time / regional_evolution_period)
	if _region_speed == null:
		_region_speed = FastNoiseLite.new()
		_region_dir = FastNoiseLite.new()
	_region_speed.seed = wind_seed + 101
	_region_dir.seed = wind_seed + 202
	for n in [_region_speed, _region_dir]:
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 1.0
	var spd := wind_speed * (1.0 + clampf(_region_speed.get_noise_3dv(p) * 1.5, -1.0, 1.0) * regional_speed_variation)
	var variation := 0.0 if wind_override_enabled else regional_direction_variation_deg
	var ang := wind_direction + deg_to_rad(clampf(_region_dir.get_noise_3dv(p) * 1.5, -1.0, 1.0) * variation)
	return Vector2.from_angle(ang) * spd


## Debug override of the incoming wind. `bearing_deg` is a compass bearing the wind comes FROM
## (0 = N = -Z, 90 = E = +X, clockwise from above). Speed is unchanged; the direction applies immediately.
func set_wind_from_bearing(bearing_deg: float) -> void:
	wind_override_enabled = true
	wind_override_angle = bearing_to_wind_angle(bearing_deg)
	_compose_wind(-1.0)
	weather_changed.emit()


func clear_wind_override() -> void:
	wind_override_enabled = false


## Wind-vector angle (radians in the XZ plane, as used by `wind_direction`) for a "from" compass bearing.
static func bearing_to_wind_angle(bearing_deg: float) -> float:
	var b := deg_to_rad(bearing_deg)
	return wrapf(atan2(cos(b), -sin(b)), -PI, PI)


func begin_manual_debug(instant: bool) -> void:
	if not OS.is_debug_build():
		return
	if not manual_active:
		_manual_restore = {"target": _target.duplicate(), "preset": _preset, "direction": target_wind_direction_deg,
			"gusts": gusts_enabled, "regional": regional_wind_enabled, "cycle_next": _cycle_next, "time": simulation_time}
		target_wind_direction_deg = rad_to_deg(wind_direction)
		base_wind_direction = wind_direction
		clear_wind_override()
	manual_immediate = instant

func set_manual_targets(speed: float, hs: float, direction_deg: float) -> void:
	if manual_active:
		set_target(clampf(speed, 0.0, 30.0), direction_deg, clampf(hs, 0.0, 6.0), manual_immediate, _target.foam, _target.spray, _target)

func end_manual_debug() -> void:
	if not manual_active:
		return
	var saved := _manual_restore
	_manual_restore = {}
	manual_immediate = false
	gusts_enabled = saved.gusts
	regional_wind_enabled = saved.regional
	_preset = saved.preset
	_cycle_next = saved.cycle_next
	if _cycle_next >= 0.0:
		_cycle_next += simulation_time - float(saved.time)
	var target: Dictionary = saved.target
	set_target(target.wind_speed, saved.direction, target.hs, false, target.foam, target.spray, target)
	preset_changed.emit(_preset)


func get_wind_direction_vector() -> Vector2:
	return Vector2.from_angle(wind_direction)


func is_transitioning() -> bool:
	return _transitioning


func get_transition_progress() -> float:
	return 1.0 if not _transitioning else clampf(_elapsed / maxf(transition_duration, 0.001), 0.0, 1.0)


func set_preset(value: Preset, instant := false) -> void:
	_preset = value
	var p: Dictionary = PRESETS[value]
	set_target(p.wind_speed, target_wind_direction_deg, p.hs, instant, p.foam, p.spray, p)
	_cycle_next = -1.0
	preset_changed.emit(value)


func set_target(speed: float, direction_deg: float, hs: float, instant := false, foam := -1.0, spray := -1.0, extra := {}) -> void:
	target_wind_direction_deg = direction_deg
	_target = {"wind_speed": maxf(speed, 0.0), "hs": maxf(hs, 0.0), "foam": foam if foam >= 0.0 else foam_multiplier, "spray": spray if spray >= 0.0 else spray_multiplier}
	for key in ATMOSPHERE:
		_target[key] = extra.get(key, get(ATMOSPHERE[key]))
	if instant or transition_duration <= 0.0 or not is_inside_tree():
		_apply_immediate(_target)
		return
	_from = {"wind_speed": base_wind_speed, "hs": significant_wave_height, "foam": foam_multiplier, "spray": spray_multiplier}
	for key in ATMOSPHERE:
		_from[key] = get(ATMOSPHERE[key])
	_from_dir = base_wind_direction
	_elapsed = 0.0
	_transitioning = true


func _apply_immediate(p: Dictionary) -> void:
	base_wind_speed = p.get("wind_speed", base_wind_speed)
	significant_wave_height = p.get("hs", significant_wave_height)
	foam_multiplier = p.get("foam", foam_multiplier)
	spray_multiplier = p.get("spray", spray_multiplier)
	for key in ATMOSPHERE:
		if p.has(key):
			set(ATMOSPHERE[key], p[key])
	base_wind_direction = _target_dir
	_transitioning = false
	_compose_wind()
	weather_changed.emit()


func _process(delta: float) -> void:
	simulation_time += delta
	if automatic_weather_enabled and not manual_active:
		_update_cycle()
	_blend = move_toward(_blend, 1.0 if procedural_wind_enabled else 0.0, delta / PROCEDURAL_FADE_TIME)
	if not _transitioning:
		_compose_wind(delta)
		weather_changed.emit()
		return
	_elapsed += delta
	var t := clampf(_elapsed / transition_duration, 0.0, 1.0)
	var s := t * t * (3.0 - 2.0 * t)
	base_wind_speed = lerpf(_from.wind_speed, _target.wind_speed, s)
	significant_wave_height = lerpf(_from.hs, _target.hs, s)
	foam_multiplier = lerpf(_from.foam, _target.foam, s)
	spray_multiplier = lerpf(_from.spray, _target.spray, s)
	for key in ATMOSPHERE:
		set(ATMOSPHERE[key], lerpf(_from[key], _target[key], s))
	base_wind_direction = lerp_angle(_from_dir, _target_dir, s)
	if t >= 1.0:
		_transitioning = false
	_compose_wind(delta)
	weather_changed.emit()


func _cycle_rng(index: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(cycle_seed, 7919, index))
	return rng


func _cycle_duration(index: int) -> float:
	var lo := minf(cycle_min_minutes, cycle_max_minutes)
	return _cycle_rng(index).randf_range(lo, maxf(cycle_min_minutes, cycle_max_minutes)) * 60.0


func next_cycle_preset(current: Preset, roll: float) -> Preset:
	var w: Vector3 = cycle_transitions[current] if current < cycle_transitions.size() else Vector3(0, 1, 0)
	if current == Preset.CALM:
		w.x = 0.0
	if current == Preset.STORM:
		w.z = 0.0
	w = Vector3(maxf(w.x, 0.0), maxf(w.y, 0.0), maxf(w.z, 0.0))
	var total := w.x + w.y + w.z
	if total <= 0.0:
		return current
	var r := roll * total
	if r < w.x:
		return (current - 1) as Preset
	if r < w.x + w.y:
		return current
	return (current + 1) as Preset


func _update_cycle() -> void:
	if _cycle_next < 0.0:
		_cycle_index = 0
		_cycle_next = simulation_time + _cycle_duration(0)
	while simulation_time >= _cycle_next:
		_cycle_index += 1
		var nxt := next_cycle_preset(_preset, _cycle_rng(_cycle_index).randf())
		var start := _cycle_next
		_cycle_next = start + _cycle_duration(_cycle_index)
		if nxt != _preset:
			var keep := _cycle_next
			set_preset(nxt)
			_cycle_next = keep


func _reset_wind_noise() -> void:
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.seed = wind_seed
	_noise.frequency = 1.0
	_noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	_seg_len = -1.0
	_gust_slot = -1


func _rng(stream: int, index: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(wind_seed, stream, index))
	return rng


# Prevailing direction offset in [-1, 1] (scaled by the current range later); segment 0 starts at the preset direction.
func _unit_offset(index: int) -> float:
	return 0.0 if index <= 0 else _rng(1, index).randf_range(-1.0, 1.0)


func _load_segment(index: int) -> void:
	_segment = index
	_seg_len = _rng(0, index).randf_range(DIRECTION_INTERVAL_MIN, DIRECTION_INTERVAL_MAX)
	_seg_a = _unit_offset(index)
	_seg_b = _unit_offset(index + 1)


# Storm factor: 0 at Normal wind (10 m/s) and below, 1 at Storm wind (24 m/s).
func _storm_factor() -> float:
	return clampf((base_wind_speed - 10.0) / 14.0, 0.0, 1.0)


func _procedural_direction_offset() -> float:
	if _seg_len < 0.0 or simulation_time < _segment_start:
		_segment_start = 0.0
		_load_segment(0)
	while simulation_time >= _segment_start + _seg_len:
		_segment_start += _seg_len
		_load_segment(_segment + 1)
	var f := (simulation_time - _segment_start) / _seg_len
	f = f * f * (3.0 - 2.0 * f)
	var range_deg := lerpf(direction_range_normal_deg, direction_range_storm_deg, _storm_factor())
	return deg_to_rad(range_deg) * lerpf(_seg_a, _seg_b, f)


# Fractional speed increase from the seeded gust active at simulation_time (gusts never overlap: one slot each).
func _gust_factor() -> float:
	if not gusts_enabled or gust_strength <= 0.0:
		return 0.0
	var slot := int(floor(simulation_time / gust_interval))
	if slot != _gust_slot:
		_gust_slot = slot
		var rng := _rng(2, slot)
		var has_gust := rng.randf() < gust_probability
		var duration := rng.randf_range(GUST_DURATION_MIN, GUST_DURATION_MAX)
		var start := rng.randf_range(0.0, maxf(gust_interval - duration, 0.0))
		_gust_start = slot * gust_interval + start
		_gust_duration = duration if has_gust else 0.0
		_gust_amount = rng.randf_range(GUST_INCREASE_MIN, GUST_INCREASE_MAX)
	var t := simulation_time - _gust_start
	if _gust_duration <= 0.0 or t < 0.0 or t > _gust_duration:
		return 0.0
	var rise := _gust_duration * 0.35
	var fall := _gust_duration * 0.5
	var env := smoothstep(0.0, rise, t) * (1.0 - smoothstep(_gust_duration - fall, _gust_duration, t))
	return _gust_amount * gust_strength * env


## delta < 0 snaps the direction to its target (initial state / instant changes).
func _compose_wind(delta := -1.0) -> void:
	_composed_blend = _blend
	var target_dir := base_wind_direction
	var speed := base_wind_speed
	sustained_wind_speed = base_wind_speed
	if manual_active:
		wind_speed = base_wind_speed * (1.0 + _gust_factor())
		wind_direction = base_wind_direction
		return
	if _blend > 0.0:
		var phase := simulation_time / wind_variation_period
		# Two incommensurate octaves give a slow, non-repeating variation in [-1, 1].
		var n := 0.7 * _noise.get_noise_1d(phase) + 0.3 * _noise.get_noise_1d(phase * 2.7 + 101.0)
		sustained_wind_speed = maxf(base_wind_speed * (1.0 + n * wind_variation_strength * _blend), 0.0)
		speed = sustained_wind_speed * (1.0 + _gust_factor() * _blend)
		target_dir += _procedural_direction_offset() * _blend
	wind_speed = maxf(speed, 0.0)
	if wind_override_enabled:
		wind_direction = wind_override_angle
		return
	if delta < 0.0:
		wind_direction = wrapf(target_dir, -PI, PI)
		return
	var rate := deg_to_rad(lerpf(direction_rate_normal_deg_s, direction_rate_storm_deg_s, _storm_factor()))
	var step := rate * delta
	wind_direction = wrapf(wind_direction + clampf(angle_difference(wind_direction, target_dir), -step, step), -PI, PI)
