extends Node
## Applies the two-sided sail polar at each sampled center of effort, once per physics tick.
const WindSampler := preload("res://ocean_v2/sailing/sail_apparent_wind.gd")
const StagedSails := preload("res://ocean_v2/sailing/staged_sail_controller.gd")
const LOW_SPEED_FADE_END_M_S := 3.0

@export var apparent_wind: WindSampler
var last_extra_drive_n := 0.0
@onready var _ship := get_parent() as BaseShip


## Lift and drag per unit dynamic pressure and area, in ship axes.
## unit_flow points downwind. The sail section rotates about the rig's mechanical axis.
static func force_coefficient(sail: SailDef, trim_rad: float, unit_flow: Vector3) -> Vector3:
	var axis := sail.pivot_axis.normalized()
	if axis == Vector3.ZERO:
		return Vector3.ZERO
	var rest := sail.rest_normal.slide(axis).normalized()
	var normal := rest.rotated(axis, trim_rad)
	var sin_alpha := clampf(unit_flow.dot(normal), -1.0, 1.0)
	# The perpendicular component has length cos(α), so the signed lift
	# coefficient is 2 sin(α) cos(α) even at broadside, where lift vanishes.
	var lift := 2.0 * sin_alpha * (normal - sin_alpha * unit_flow)
	var drag := 2.0 * sin_alpha * sin_alpha * unit_flow
	return lift + drag


func _physics_process(_delta: float) -> void:
	last_extra_drive_n = 0.0
	_ship.last_sail_force = Vector3.ZERO
	_ship.last_sail_yaw_torque = 0.0
	_ship.last_wind_speed = apparent_wind.true_wind_velocity_m_s.length()
	if not _ship.sail_forces_enabled:
		return
	var sails := _ship.sail_controller
	var ship_to_world := _ship.global_basis.orthonormalized()
	var com_offset := _ship.global_basis * _ship.center_of_mass
	var profile := _ship.physics_config
	# Pressure drives both forces. Scale it once, before the main/assist split.
	var condition := _ship.modifiers.sail_condition() if _ship.modifiers != null else profile.sail_condition
	var air_density := profile.air_density * condition
	var gain := 1.0
	var extra_drive_gain := 0.0
	var forward := (ship_to_world * ShipAxes.FORWARD).slide(Vector3.UP).normalized()
	var first_group := PackedStringArray()
	if profile.low_speed_sail_force_multiplier != 1.0 or profile.stage_one_forward_drive != null:
		var velocity := _ship.horizontal_velocity_through_water_m_s()
		gain = lerpf(profile.low_speed_sail_force_multiplier, 1.0, smoothstep(0.0, LOW_SPEED_FADE_END_M_S, velocity.length()))
		var staged := sails as StagedSails
		if profile.stage_one_forward_drive != null and staged != null and not staged.stages.is_empty():
			first_group = staged.stages[0]
			extra_drive_gain = profile.stage_one_forward_drive.sample(maxf(velocity.dot(forward), 0.0))
	var wind_pressure := 0.5 * air_density * apparent_wind.true_wind_velocity_m_s.length_squared()
	var extra_drive_n := 0.0
	for i in sails.rig.sails.size():
		var sail := sails.rig.sails[i]
		var area := sail.area * sails.deployment[i]
		var sample := apparent_wind.samples[sail.id]
		if area <= 0.0 or sample.speed_m_s == 0.0:
			continue
		var q := 0.5 * air_density * sample.speed_m_s * sample.speed_m_s
		var coefficient := force_coefficient(sail, sails.angles[i], sample.ship_local_m_s.normalized())
		var world_coefficient := ship_to_world * coefficient
		var force := world_coefficient * (q * area * gain)
		_ship.apply_force(force, sample.centre_offset_world_m)
		_ship.last_sail_force += force
		_ship.last_sail_yaw_torque += (sample.centre_offset_world_m - com_offset).cross(force).y
		if extra_drive_gain > 0.0 and first_group.has(sail.id):
			var drive := maxf(world_coefficient.dot(forward), 0.0)
			extra_drive_n += drive * area * minf(q, wind_pressure) * extra_drive_gain
	last_extra_drive_n = extra_drive_n
	if extra_drive_n > 0.0:
		var extra_force := forward * extra_drive_n
		_ship.apply_central_force(extra_force)
		_ship.last_sail_force += extra_force
