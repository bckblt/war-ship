extends Node
## Applies the two-sided sail polar at each sampled center of effort, once per physics tick.
const WindSampler := preload("res://ocean_v2/sailing/sail_apparent_wind.gd")

@export var apparent_wind: WindSampler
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
	_ship.last_sail_force = Vector3.ZERO
	_ship.last_sail_yaw_torque = 0.0
	_ship.last_wind_speed = _ship.ocean_provider.true_wind_velocity_m_s.length()
	if not _ship.sail_forces_enabled:
		return
	var sails := _ship.sail_controller
	var ship_to_world := _ship.global_basis.orthonormalized()
	var com_offset := _ship.global_basis * _ship.center_of_mass
	var air_density := _ship.physics_config.air_density
	for i in sails.rig.sails.size():
		var sail := sails.rig.sails[i]
		var area := sail.area * sails.deployment[i]
		var sample := apparent_wind.samples[sail.id]
		if area <= 0.0 or sample.speed_m_s == 0.0:
			continue
		var q := 0.5 * air_density * sample.speed_m_s * sample.speed_m_s
		var coefficient := force_coefficient(sail, sails.angles[i], sample.ship_local_m_s.normalized())
		var force := (ship_to_world * coefficient) * (q * area)
		_ship.apply_force(force, sample.centre_offset_world_m)
		_ship.last_sail_force += force
		_ship.last_sail_yaw_torque += (sample.centre_offset_world_m - com_offset).cross(force).y
