extends Node3D

@export var forward_speed := 16.0
@export var reverse_speed := 6.0
@export var acceleration := 5.5
@export var coast_deceleration := 2.2
@export var turn_speed_degrees := 58.0

var current_speed := 0.0


func _physics_process(delta: float) -> void:
	var throttle := 0.0
	if Input.is_physical_key_pressed(KEY_W):
		throttle += 1.0
	if Input.is_physical_key_pressed(KEY_S):
		throttle -= 1.0

	var target_speed := 0.0
	if throttle > 0.0:
		target_speed = forward_speed * throttle
	elif throttle < 0.0:
		target_speed = reverse_speed * throttle

	var speed_change := acceleration if not is_zero_approx(throttle) else coast_deceleration
	current_speed = move_toward(current_speed, target_speed, speed_change * delta)

	var steering := 0.0
	if Input.is_physical_key_pressed(KEY_A):
		steering -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		steering += 1.0

	if not is_zero_approx(steering):
		var turn_factor := lerpf(0.25, 1.0, clampf(absf(current_speed) / 8.0, 0.0, 1.0))
		var travel_direction := -1.0 if current_speed < 0.0 else 1.0
		rotation.y -= deg_to_rad(turn_speed_degrees) * steering * turn_factor * travel_direction * delta

	position += ShipAxes.forward_of(global_transform) * current_speed * delta
