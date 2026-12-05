class_name OceanClock
extends Node
## Elapsed simulation time for this instance, driven by Godot's 60 Hz physics tick.

signal time_changed(simulation_time_s: float)

var simulation_time_s := 0.0:
	set(value):
		simulation_time_s = value
		time_changed.emit(value)

var _physics_frame := -1


func _physics_process(delta: float) -> void:
	physics_time(delta)


## A rigid body's force callback can run before this node's physics callback.
## Whichever runs first publishes the one snapshot for that physics tick.
func physics_time(step: float) -> float:
	var frame := Engine.get_physics_frames()
	if frame != _physics_frame and is_physics_processing() and can_process():
		_physics_frame = frame
		simulation_time_s += step
	return simulation_time_s
