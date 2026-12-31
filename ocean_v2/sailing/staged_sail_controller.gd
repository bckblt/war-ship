extends SailController
## Each stage lists the sails added by one W press, in ascending stage order.
@export var stages: Array[PackedStringArray] = []

var target_stage := 0
var _start_fraction := PackedFloat32Array()
var _target_fraction := PackedFloat32Array()
var _elapsed_s := PackedFloat64Array()


func _ready() -> void:
	var ship := get_parent() as BaseShip
	setup(ship.sail_rig, null, duration)
	_start_fraction = deployment.duplicate()
	_target_fraction = deployment.duplicate()
	_elapsed_s.resize(rig.sails.size())
	ship.sail_controller = self
	ship.sail_animator = $SailAnimator
	if not ship.sail_animator.setup(ship, self):
		push_warning("SailAnimator could not find the skeleton at %s" % rig.skeleton_path)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.is_canceled():
		return
	var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	match code:
		KEY_W: step_stage(1)
		KEY_S: step_stage(-1)
		_: return
	get_viewport().set_input_as_handled()


func step_stage(step: int) -> void:
	if step != 1 and step != -1:
		return
	if step > 0 and external_lock.is_valid() and external_lock.call():
		return
	var next := clampi(target_stage + step, 0, stages.size())
	if next == target_stage:
		return
	var group := stages[maxi(target_stage, next) - 1]
	var goal := 1.0 if next > target_stage else 0.0
	target_stage = next
	for i in rig.sails.size():
		if group.has(rig.sails[i].id):
			_start_fraction[i] = deployment[i]
			_target_fraction[i] = goal
			_elapsed_s[i] = 0.0
	transitioning = true
	transition_started.emit(target_stage, false)
	advance(0.0)


func targets_fully_furled() -> bool:
	return target_stage == 0


func advance(delta: float) -> void:
	if not transitioning:
		return
	progress = 1.0
	for i in rig.sails.size():
		if deployment[i] == _target_fraction[i]:
			continue
		_elapsed_s[i] += delta
		var t := clampf(_elapsed_s[i] / duration, 0.0, 1.0) if duration > 0.0 else 1.0
		deployment[i] = lerpf(_start_fraction[i], _target_fraction[i], smoothstep(0.0, 1.0, t))
		progress = minf(progress, t)
	transitioning = progress < 1.0
	if not transitioning:
		transition_finished.emit(target_stage)
