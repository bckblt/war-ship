extends "res://validation/p13/chain.gd"

var raid: int
var rows: Array[String] = []


func _run() -> void:
	await _port_run()
	if failures.is_empty():
		await _strait_run()
	if failures.is_empty():
		await _loss_run()
	for row in rows:
		print(row)
	await _finish("P14 | 3 profiles | 2 returns | sink wins same tick | no duplication")


func _start_profile() -> void:
	requests.clear()
	await _begin()
	raid = plan.raid_id
	lane = harbor.strait
	anchor = scene.player.anchor_controller
	_check(harbor.state == Harbor.State.AT_SEA and plan.before == initial, "Launch snapshot")
	port.exit_requested.emit(raid - 1, Combat.PLAYER_ID, Port.ROUTE)
	lane.exit_requested.emit(raid, Combat.TARGET_ID, Strait.ROUTE)
	_tap(KEY_BACKSPACE)
	await _place(port.bay.global_position)
	_check(requests.is_empty() and plan.stock == baseline and current_scene == harbor, "Foreign request or reload")


func _port_run() -> void:
	await _start_profile()
	manifest = scene.target_hull.cargo.duplicate(true)
	scene.combat.sunk.connect(func(loss): losses.append(loss))
	await _sink_brig(18.0)
	if not is_instance_valid(wreck):
		return
	_tap(KEY_X)
	await _wait_lit()
	_tap(KEY_F)
	await _frames(181)
	_check(salvage.used() == 4 and not wreck.crates.has(manifest.keys()[0]), "Wood not transferred")
	_check(scene.get_node("Cannon").ammunition == 12, "Two salvos required")
	await _frames(1618)
	_check(plan.stock == {&"iron": 72, &"chain": 36, &"salt": 8, &"tea": 4, &"wood": 4}, "Fener totals")
	await _verify(Port.ROUTE, true, true)
	if failures.is_empty():
		_press_button("iron_more")
		await _embark()
		harbor._request_exit(raid, Combat.PLAYER_ID, Port.ROUTE)
		await _frames(3)
		_check(plan.raid_id != raid and harbor.state == Harbor.State.AT_SEA and plan.stock.wood == 4, "Second voyage")
		_check(harbor.port.elapsed == 0.0 and harbor.strait.elapsed == 0.0 and requests.size() == 1, "Leaked timer or event")


func _strait_run() -> void:
	await _start_profile()
	_tap(KEY_X)
	await _wait_lit()
	_key(KEY_C, true)
	await _frames(120)
	_key(KEY_C, false)
	_check(anchor.state == Anchor.LOST and not plan.repair_anchor(), "At-sea repair")
	_pose(1, 0, 4)
	_tap(KEY_W)
	await _frames(1200)
	_check(plan.stock == initial, "Corridor totals")
	await _verify(Strait.ROUTE, true, false)
	if failures.is_empty():
		_check(not plan.anchor_owned, "Automatic anchor")
		_press_button("Repair")
		_check(plan.anchor_owned and not plan.repair_anchor(), "Dock repair")
		print("anchor restored at dock only")


func _loss_run() -> void:
	await _start_profile()
	_tap(KEY_X)
	await _wait_lit()
	# Connect after Harbor so the real 30 s signal arrives before the lethal hit.
	port.exit_requested.connect(_fatal_hit, CONNECT_ONE_SHOT)
	await _frames(1799)
	_check(port.requested and requests.is_empty() and not plan.ship_owned, "Sinking priority")
	_check(salvage.wrecks.size() == 1 and salvage.wrecks.values()[0].crates == onboard, "Loss cargo")
	await _frames(340)
	_check(plan.stock == baseline and not is_instance_valid(scene.player), "Loss totals or cleanup")
	await _verify(Harbor.SUNK, false, false)
	_check(not plan.repair_anchor() and not plan.problem().is_empty(), "Ghost ship")
	harbor.launch()
	await _frames(3)
	_check(harbor.battle == null and plan.stock == baseline, "Free relaunch")


func _fatal_hit(_raid: int, _captain: StringName, _route: StringName) -> void:
	print("exit then lethal hits at physics tick ", Engine.get_physics_frames())
	for i in 24:
		var hit := Shot.Impact.new()
		hit.kind = Shot.Kind.HULL
		hit.shot_id = i + 1
		hit.target_id = Combat.PLAYER_ID
		hit.shooter_id = Combat.TARGET_ID
		hit.position = scene.player.global_position
		_check(scene.combat.apply_impact(hit), "Lethal volley")


func _verify(route: StringName, ship: bool, chain: bool) -> void:
	_check(harbor.state == Harbor.State.RESOLVED and harbor.exit_route == route, "Route")
	_check(plan.ship_owned == ship and plan.guns == (24 if ship else 0) and plan.anchor_owned == chain, "Equipment")
	_check(scene.player_hull.cargo.is_empty() and scene.get_node("Cannon").ammunition == 0 and scene.get_node("Cannon").chain_ammunition == 0, "Dual ownership")
	var stock := plan.stock.duplicate()
	port.exit_requested.emit(raid, Combat.PLAYER_ID, Port.ROUTE)
	lane.exit_requested.emit(raid, Combat.PLAYER_ID, Strait.ROUTE)
	await _frames(6)
	_check(plan.stock == stock and requests.size() == int(ship), "Replay")
	_check(is_instance_valid(harbor.result_layer), "Missing results")
	if not is_instance_valid(harbor.result_layer):
		return
	rows.append("%s | iron/salt/tea/wood 96/8/4/0 -> %d/%d/%d/%d | ship/anchor/guns 1/1/24 -> %d/%d/%d | exits %d" %
		[route, stock.iron, stock.salt, stock.tea, stock.get(&"wood", 0), int(ship), int(chain), plan.guns, requests.size()])
	_snapshot("p14-" + route)
	await _frames(3)
	var button: Button = harbor.result_layer.get_node("Results/Return")
	var pos := button.get_global_rect().get_center()
	_move(pos)
	_button(pos, LEFT, true)
	_button(pos, LEFT, false)
	await _frames(5)
	harbor._request_exit(raid, Combat.PLAYER_ID, route)
	_check(harbor.state == Harbor.State.PREPARING and plan.raid_id == 0 and plan.stock == stock, "Return to dock")
	_check(not is_instance_valid(scene) and not is_instance_valid(port) and not is_instance_valid(lane), "Stale world")
	_check(harbor.result_layer == null and harbor.exit_route.is_empty() and plan.loaded.is_empty(), "Stale state")
