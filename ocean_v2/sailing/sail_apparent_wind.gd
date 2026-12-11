class_name SailApparentWind
extends Node
## Per-sail apparent air velocity on the current physics tick.

class Sample:
	## Yard angle at sampling time, before automatic trim advances.
	var trim_angle_rad := 0.0
	## World-space offset from the body origin, as required by RigidBody3D.apply_force.
	var centre_offset_world_m := Vector3.ZERO
	var world_m_s := Vector3.ZERO
	var ship_local_m_s := Vector3.ZERO
	var speed_m_s := 0.0
	## Signed radians from the bow toward starboard. Zero for a vanishing horizontal projection.
	var wind_from_bearing_rad := 0.0

## Live samples keyed by SailDef.id, updated in place.
var samples: Dictionary[StringName, Sample] = {}
## World-space true wind at the ship for the current physics tick, in m/s.
var true_wind_velocity_m_s := Vector3.ZERO

@onready var _ship := get_parent() as BaseShip


func _ready() -> void:
	for sail in _ship.sail_rig.sails:
		samples[sail.id] = Sample.new()


func _sample_true_wind() -> Vector3:
	if is_instance_valid(_ship.ocean_provider):
		return _ship.ocean_provider.true_wind_velocity_m_s
	if is_instance_valid(_ship.ocean) and is_instance_valid(_ship.ocean.weather):
		var position := _ship.global_position
		var wind := _ship.ocean.weather.get_wind_velocity(Vector2(position.x, position.z))
		return Vector3(wind.x, 0.0, wind.y)
	return Vector3.ZERO


func _physics_process(_delta: float) -> void:
	true_wind_velocity_m_s = _sample_true_wind()
	var basis := _ship.global_basis
	var world_to_ship := basis.orthonormalized().transposed()
	var com_offset_world := basis * _ship.center_of_mass
	var linear := _ship.linear_velocity
	var angular := _ship.angular_velocity
	var controller := _ship.sail_controller
	var animator := _ship.sail_animator
	for i in controller.rig.sails.size():
		var sail := controller.rig.sails[i]
		var sample := samples[sail.id]
		sample.trim_angle_rad = controller.angles[i]
		var deployment := controller.deployment[i]
		var pose := sail.pose_transform(sample.trim_angle_rad, animator.furl_scale(deployment))
		# The gathered mesh represents the sail at the furl point once the sheet is hidden.
		var rest_point := sail.furl_point if deployment <= animator.furled_threshold else sail.centre_of_effort
		sample.centre_offset_world_m = basis * (pose * rest_point)
		var point_velocity := linear + angular.cross(sample.centre_offset_world_m - com_offset_world)
		sample.world_m_s = true_wind_velocity_m_s - point_velocity
		sample.ship_local_m_s = world_to_ship * sample.world_m_s
		sample.speed_m_s = sample.world_m_s.length()
		var wind_from := -sample.ship_local_m_s
		var starboard := wind_from.dot(ShipAxes.STARBOARD)
		var forward := wind_from.dot(ShipAxes.FORWARD)
		sample.wind_from_bearing_rad = atan2(starboard, forward) if starboard != 0.0 or forward != 0.0 else 0.0
