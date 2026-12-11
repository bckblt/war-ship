class_name SailController
extends Node
## Shared, asset-independent sail state machine. Eases per-sail angle and deployment fraction toward the target
## SailConfig over `duration` seconds. Selection is locked while transitioning; key `emergency_key` always interrupts.
## Exposes instantaneous `angles` / `deployment` (parallel to rig.sails) for future force calculations.

signal transition_started(key: int, emergency: bool)
signal transition_finished(key: int)

@export var duration := 3.0
@export var emergency_key := 4

var external_lock := Callable() ## returns true while something else (anchor) forbids opening sails
var rig: SailRig
var config_set: SailConfigSet
var current_key := 4 ## last completed or currently targeted configuration
var target_key := 4
var transitioning := false
var progress := 0.0 ## 0..1 of the current transition (time-based)
var angles := PackedFloat32Array() ## radians, instantaneous
var deployment := PackedFloat32Array() ## 0 furled .. 1 set, instantaneous
var _from_angles := PackedFloat32Array()
var _from_deploy := PackedFloat32Array()
var _active_duration := 0.0 ## Snapshot at the start of each transition.
var _elapsed := 0.0


## An unconfigured rig starts fully furled at neutral trim.
func setup(p_rig: SailRig, p_set: SailConfigSet, p_duration: float) -> void:
	rig = p_rig
	config_set = p_set
	duration = p_duration
	target_key = config_set.default_key if config_set != null else 0
	current_key = target_key
	angles.resize(rig.sails.size())
	deployment.resize(rig.sails.size())
	transitioning = false
	progress = 1.0
	if config_set == null:
		angles.fill(0.0)
		deployment.fill(0.0)
		return
	var c := config_set.get_config(target_key)
	for i in rig.sails.size():
		angles[i] = c.angle_rad(rig.sails[i].id)
		deployment[i] = 1.0 if c.is_deployed(rig.sails[i].id) else 0.0


func is_locked() -> bool:
	return transitioning


func targets_fully_furled() -> bool:
	return target_key == emergency_key


## Returns true if the request was accepted.
func request(key: int) -> bool:
	if config_set == null or config_set.get_config(key) == null:
		return false
	if key == target_key:
		return false
	var emergency := key == emergency_key
	if not emergency and external_lock.is_valid() and external_lock.call():
		return false
	if transitioning and not emergency:
		return false
	_from_angles = angles.duplicate()
	_from_deploy = deployment.duplicate()
	target_key = key
	_active_duration = duration
	_elapsed = 0.0
	progress = 0.0
	transitioning = true
	transition_started.emit(key, emergency)
	if _active_duration <= 0.0:
		advance(0.0)
	return true


func advance(delta: float) -> void:
	if not transitioning:
		return
	_elapsed += delta
	var t := 1.0 if _active_duration <= 0.0 else clampf(_elapsed / _active_duration, 0.0, 1.0)
	progress = t
	var w := t * t * (3.0 - 2.0 * t)
	var c := config_set.get_config(target_key)
	for i in rig.sails.size():
		var id := rig.sails[i].id
		var ta := c.angle_rad(id)
		var td := 1.0 if c.is_deployed(id) else 0.0
		angles[i] = lerpf(_from_angles[i], ta, w)
		deployment[i] = lerpf(_from_deploy[i], td, w)
	if t >= 1.0:
		transitioning = false
		current_key = target_key
		transition_finished.emit(current_key)


func _physics_process(delta: float) -> void:
	advance(delta)
