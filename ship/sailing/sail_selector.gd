class_name SailSelector
extends Node
## Keys 1-6 select a sail configuration and forward the request to the SailController, which owns locking.

signal configuration_requested(key: int, config: SailConfig)

var controller: SailController
var requested_key := 4


func setup(ctrl: SailController) -> void:
	controller = ctrl
	requested_key = ctrl.target_key


func request(key: int) -> bool:
	if controller == null or not controller.request(key):
		return false
	requested_key = key
	configuration_requested.emit(key, controller.config_set.get_config(key))
	return true


func requested_config() -> SailConfig:
	return controller.config_set.get_config(requested_key) if controller else null


func _unhandled_key_input(event: InputEvent) -> void:
	var e := event as InputEventKey
	if e == null or not e.pressed or e.echo:
		return
	var k := e.physical_keycode - KEY_0
	if k >= 1 and k <= 6 and request(k):
		get_viewport().set_input_as_handled()
