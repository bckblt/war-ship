class_name RudderController
extends Node
## Asset-independent rudder angle model. A = port (negative), D = starboard (positive).
## Held input accelerates angular speed up to a cap; releasing stops rotation and keeps the angle.
## No centering and no hydrodynamic forces here.

var max_angle_deg := 35.0
var acceleration_deg := 40.0 ## deg/s^2 while held
var max_rate_deg := 25.0 ## deg/s
var angle_deg := 0.0 ## positive = starboard
var rate_deg := 0.0
var steer := 0.0 ## -1 port, 0 none, +1 starboard
var input_enabled := true
var pivot := Vector3.ZERO ## ship-local rudder position
var blade_top_y := 2.0
var blade_bottom_y := -1.0
var has_blade := false


func setup(config: ShipPhysicsConfig) -> void:
	if config != null:
		max_angle_deg = config.rudder_max_angle_deg
		acceleration_deg = config.rudder_acceleration_deg
		max_rate_deg = config.rudder_max_rate_deg


func angle_rad() -> float:
	return deg_to_rad(angle_deg)


func advance(delta: float) -> void:
	if steer == 0.0:
		rate_deg = 0.0
		return
	if signf(rate_deg) != steer:
		rate_deg = 0.0
	rate_deg = clampf(rate_deg + steer * acceleration_deg * delta, -max_rate_deg, max_rate_deg)
	angle_deg += rate_deg * delta
	if absf(angle_deg) >= max_angle_deg:
		angle_deg = clampf(angle_deg, -max_angle_deg, max_angle_deg)
		rate_deg = 0.0


static func keyboard_steer() -> float:
	return float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))


func _physics_process(delta: float) -> void:
	steer = keyboard_steer() if input_enabled else 0.0
	advance(delta)
