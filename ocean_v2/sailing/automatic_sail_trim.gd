extends Node
## Trims each yard in its rotation plane using the current physics tick's wind sample.
const WindSampler := preload("res://ocean_v2/sailing/sail_apparent_wind.gd")
const Aerodynamics := preload("res://ocean_v2/sailing/sail_aerodynamics.gd")
const MIN_WIND_M_S := 0.2
const MAX_RATE_RAD_S := 20.0 * PI / 180.0
const DEADBAND_RAD := 2.0 * PI / 180.0

@export var sails: SailController
@export var apparent_wind: WindSampler
@export_range(0.0, 90.0, 0.1) var trim_limit_deg := 60.0


func _physics_process(delta: float) -> void:
	var limit := deg_to_rad(trim_limit_deg)
	for i in sails.rig.sails.size():
		var sail := sails.rig.sails[i]
		var sample := apparent_wind.samples[sail.id]
		if sample.speed_m_s < MIN_WIND_M_S:
			continue
		var current := sails.angles[i]
		var target := _optimal_trim(sail, sample.ship_local_m_s, current, limit)
		if absf(target - current) > DEADBAND_RAD:
			sails.angles[i] = move_toward(current, target, MAX_RATE_RAD_S * delta)


func _optimal_trim(sail: SailDef, wind: Vector3, current: float, limit: float) -> float:
	var flow := wind.normalized()
	# For this flat plate, forward drive is C + A cos(2θ) + B sin(2θ).
	# Three evaluations of the applied polar recover its continuous maximum.
	var neutral := Aerodynamics.force_coefficient(sail, 0.0, flow).dot(ShipAxes.FORWARD)
	var positive := Aerodynamics.force_coefficient(sail, PI / 4.0, flow).dot(ShipAxes.FORWARD)
	var negative := Aerodynamics.force_coefficient(sail, -PI / 4.0, flow).dot(ShipAxes.FORWARD)
	var cosine := 2.0 * neutral - positive - negative
	var sine := positive - negative
	if is_zero_approx(cosine) and is_zero_approx(sine):
		return current
	var ideal := wrapf(0.5 * atan2(sine, cosine), -PI / 2.0, PI / 2.0)

	# Near a headwind both mechanical stops can be equally good. Keep the
	# current side while their angular errors differ by at most the deadband.
	if absf(ideal) > limit and PI - 2.0 * absf(ideal) <= DEADBAND_RAD and current != 0.0:
		return signf(current) * limit
	return clampf(ideal, -limit, limit)
