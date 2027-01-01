extends "res://validation/p17/patrol.gd"


func _run() -> void:
	await _start()
	var anchor := guard.ship.anchor_controller
	for i in 10:
		await _frames(600)
		var radius := guard.center.distance_to(Helm.xz(guard.ship.global_position))
		print("%d s | %.2f m from center | %s | %s" % [
			(i + 1) * 10, radius, Action.keys()[guard.state], Anchor.keys()[anchor.state]])
		_check(radius <= guard.zone_radius_m and not guard.tracking and events.is_empty(), "Abandoned watch")
	_check(guard.on_station and anchor.state == Anchor.HOLDING, "Failed to moor")
	_at(Vector2(0, 75))
	await _frames(3)
	_check(anchor.state == Anchor.RETRIEVING and guard.tracking, "No pursuit from anchor")
	await _frames(610)
	_record("resumed")
	_check(anchor.state == Anchor.STOWED and guard.ship.sail_controller.target_stage > 0, "No sail after retrieval")
	await _finish("P17 | held station and resumed pursuit")
