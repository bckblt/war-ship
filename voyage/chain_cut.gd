extends Node
## A fresh key press is required for every confirmation, including after a focus change.

const Battle := preload("res://combat/combat_test.gd")
const HOLD_SECONDS := 2.0
var holding := false
var elapsed := 0.0
var battle: Battle


func _ready() -> void:
	battle = get_parent()
	process_physics_priority = 2
	get_window().focus_exited.connect(cancel)
	battle.player.anchor_controller.state_changed.connect(func(_state): cancel())


func available() -> bool:
	return battle.player_hull.afloat() and battle.player.anchor_controller != null and (
		battle.player.anchor_controller.state == AnchorController.State.HOLDING)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or key.echo or key.physical_keycode != KEY_C:
		return
	if not key.pressed or key.is_canceled():
		cancel()
	elif available():
		holding = true
	else:
		return
	get_viewport().set_input_as_handled()


func cancel() -> void:
	holding = false
	elapsed = 0.0


func _physics_process(delta: float) -> void:
	if not holding:
		return
	if not available() or not Input.is_physical_key_pressed(KEY_C):
		cancel()
		return
	elapsed += delta
	if elapsed + 0.000001 >= HOLD_SECONDS:
		battle.player.anchor_controller.cut_chain()
