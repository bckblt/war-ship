extends "res://validation/p10/departure.gd"
## Sail into the bay, then use controlled positions to exercise the other boundaries.

const Port := Harbor.FenerPort
const Anchor := AnchorController.State
const Shot := preload("res://combat/iron_shot.gd")
var port: Port
var requests: Array[Array] = []
var baseline: Dictionary
var onboard: Dictionary


func _run() -> void:
	await _begin()
	if is_instance_valid(port):
		await _sail_in()
		if OS.get_cmdline_user_args().has("--direct"):
			await _finish_timer()
			await _finish("P11 | sailed from dock to extraction without repositioning")
			return
		if failures.is_empty():
			await _leave_early()
			await _boundaries()
			await _complete()
		if failures.is_empty():
			await _sink_in_bay()
	await _finish("P11 | 29 s abort | trade, drift and sinking reset | 30 s once | no settlement")


func _begin() -> void:
	await _open_dock()
	harbor.exit_requested.connect(func(raid, captain, route):
		requests.append([raid, captain, route])
		print("request ", requests.back())
	)
	await _embark()
	port = harbor.port
	baseline = plan.stock.duplicate()
	onboard = scene.player_hull.cargo.duplicate(true)
	_check(not port.inside and not port.at_trade and not port.coast.beacon.visible, "Start outside")


func _tap(code: Key) -> void:
	_key(code, true)
	_key(code, false)


func _record(label: String) -> void:
	print(label, " | %.2f m | " % port.offset_to(port.bay).length(),
			Anchor.keys()[scene.player.anchor_controller.state], " | %.3f s | beacon " % port.elapsed,
			port.coast.beacon.visible, " | requests ", requests.size())


func _dark(label: String) -> void:
	_record(label)
	_check(port.elapsed == 0.0 and not port.coast.beacon.visible and not port.requested, label)


func _wait_lit() -> void:
	var deadline := Engine.get_physics_frames() + 550
	while port.elapsed == 0.0 and Engine.get_physics_frames() < deadline:
		await process_frame
	_record("start")
	_check(port.inside and port.coast.beacon.visible and is_equal_approx(port.elapsed, 1.0 / 60.0), "First tick")


func _sail_in() -> void:
	_record("departure")
	var center := _screen(Vector3.ZERO)
	for i in 3:
		_button(center, MOUSE_BUTTON_WHEEL_DOWN, true)
		_button(center, MOUSE_BUTTON_WHEEL_DOWN, false)
	_tap(KEY_W)
	var start := Engine.get_physics_frames()
	while port.offset_to(port.bay).length() > 30.0 and Engine.get_physics_frames() - start < 1800:
		await process_frame
	_tap(KEY_S)
	_record("S")
	await _frames(190)
	_dark("sails furled")
	_tap(KEY_X)
	await _frames(210)
	_dark("descending")
	await _wait_lit()
	print("W to start | %.2f s" % ((Engine.get_physics_frames() - start) / 60.0))


func _leave_early() -> void:
	await _frames(900)
	_record("active")
	_snapshot("p11-beacon")
	await _frames(839)
	_record("before X")
	_check(is_equal_approx(port.elapsed, 29.0) and port.coast.beacon.visible, "29 s")
	_tap(KEY_X)
	_dark("X")
	_check(requests.is_empty(), "Early exit")
	await _frames(10)
	_snapshot("p11-reset")
	await _frames(600)


func _place(point: Vector3) -> void:
	scene.player.global_position = point - Vector3.UP
	scene.player.linear_velocity = Vector3.ZERO
	scene.player.angular_velocity = Vector3.ZERO
	await _frames(5)


func _boundaries() -> void:
	await _place(port.trade.global_position)
	_dark("trade pier")
	_check(port.at_trade and not port.inside, "Separate trade volume")
	_tap(KEY_X)
	await _frames(420)
	_dark("trade moored")
	_check(scene.player.anchor_controller.state == Anchor.HOLDING, "Moored at trade pier")
	_snapshot("p11-trade")
	await _frames(4)
	_tap(KEY_X)
	await _frames(610)
	await _place(port.bay.global_position)
	_tap(KEY_X)
	await _wait_lit()
	await _frames(90)
	port.trading = true
	_dark("trading")
	await _frames(30)
	_dark("still trading")
	port.trading = false
	await _wait_lit()
	await _frames(90)
	await _place(port.bay.global_position + Vector3.BACK * 32.0)
	_dark("outside while holding")
	_check(not port.inside and scene.player.anchor_controller.state == Anchor.HOLDING, "Outside without lifting")
	_check(requests.is_empty(), "Boundary resets must not request extraction")


func _complete() -> void:
	scene.player.global_position = port.bay.global_position - Vector3.UP
	scene.player.linear_velocity = Vector3.ZERO
	await _wait_lit()
	await _finish_timer()


func _finish_timer() -> void:
	await _frames(1798)
	_record("last incomplete tick")
	_check(port.coast.beacon.visible and requests.is_empty() and is_equal_approx(port.elapsed, 1799.0 / 60.0), "Early completion")
	await _frames(1)
	_record("30.000 s")
	_check(port.requested and not port.coast.beacon.visible, "Completion light")
	_check(requests == [[plan.raid_id, Combat.PLAYER_ID, Port.ROUTE]], "Request identity or count")
	_snapshot("p11-exit")
	await _frames(100)
	_tap(KEY_X)
	await _frames(4)
	_check(requests.size() == 1 and plan.stock == baseline and onboard == scene.player_hull.cargo, "Settlement or replay")
	print("after request | stock ", plan.stock, " | hold ", salvage.used(), " | requests ", requests.size())


func _sink_in_bay() -> void:
	await _begin()
	await _place(port.bay.global_position)
	_tap(KEY_X)
	await _wait_lit()
	await _frames(60)
	_record("before lethal damage")
	for i in 24:
		var hit := Shot.Impact.new()
		hit.kind = Shot.Kind.HULL
		hit.shot_id = i + 1
		hit.target_id = Combat.PLAYER_ID
		hit.shooter_id = Combat.TARGET_ID
		hit.position = scene.player.global_position
		_check(scene.combat.apply_impact(hit), "Controlled P07 impact")
	_dark("sunk")
	await _frames(340)
	_check(not is_instance_valid(scene.player) and not port.coast.beacon.visible and requests.size() == 1, "Death cleanup")
