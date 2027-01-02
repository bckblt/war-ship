extends "res://validation/p11/lighthouse.gd"
## Real dock and helm input at fixed 60 Hz. Each launch uses the same weather and timing.

const Repair := Combat.Repairs
const Part := Repair.Part
const KNOTS := 3600.0 / 1852.0
var job: Repair
var captain: Battle.Hull
var shot_id := 0
var trials := {}


func _run() -> void:
	for label in ["healthy", "torn", "repaired"]:
		await _launch(label)
	if failures.is_empty():
		_compare()
		await _hull_run()
	if failures.is_empty():
		await _interruptions()
	if failures.is_empty():
		await _patrol()
	await _finish("P20 | sail thrust and speed | cap | fire | shortages | single job | sink | exit | patrol")


func _load_supplies(wood: int, cloth: int, rope: int, capture := false) -> void:
	await _open_dock()
	_press_button("RepairTab")
	await _frames(2)
	_press_button("wood_more", wood)
	_press_button("cloth_more", cloth)
	_press_button("rope_more", rope)
	_check(plan.used() == 1 + wood + cloth + rope and initial == plan.stock, "Draft or warehouse")
	if capture:
		_snapshot("p20-dock")
		await _frames(3)
	_press_button("CargoTab")
	await _frames(2)
	_check(plan.draft.wood == wood and plan.draft.cloth == cloth and plan.draft.rope == rope, "Lost tab draft")
	await _embark()
	job = scene.repairs
	captain = scene.player_hull
	_check(_items() == Vector3i(wood, cloth, rope), "Wrong onboard counts")
	_check(plan.stock.wood == 4 - wood and plan.stock.cloth == 4 - cloth and plan.stock.rope == 4 - rope, "Wrong debit")
	baseline = plan.stock.duplicate()
	for i in 3:
		_button(_screen(Vector3.ZERO), MOUSE_BUTTON_WHEEL_DOWN, true)
		_button(_screen(Vector3.ZERO), MOUSE_BUTTON_WHEEL_DOWN, false)


func _items() -> Vector3i:
	return Vector3i(job.amount(&"wood"), job.amount(&"cloth"), job.amount(&"rope"))


func _log_state(label: String) -> void:
	print("%s | HP %d/%d cap %d | sails %.2f | wood cloth rope " % [
		label, captain.health, captain.maximum, job.ceiling_hp(), captain.sail_condition()],
		_items(), " | slots ", salvage.used(), " | ", Part.keys()[job.active], " %.3f s | burning " % job.elapsed, captain.fire != null)


func _hit(ammo: Shot.Ammo, count: int) -> void:
	for i in count:
		shot_id += 1
		var hit := Shot.Impact.new()
		hit.ammo = ammo
		hit.kind = Shot.Kind.RIG if ammo == Shot.Ammo.CHAIN else Shot.Kind.HULL
		hit.shot_id = shot_id
		hit.shooter_id = Combat.TARGET_ID
		hit.target_id = Combat.PLAYER_ID
		hit.position = scene.player.global_position
		_check(scene.combat.apply_impact(hit), "Hit rejected")


func _launch(label: String) -> void:
	await _load_supplies(0, 1, 1)
	var ship := scene.player
	var ocean := ship.ocean
	ocean.weather.set_preset(WeatherManager.Preset.NORMAL, true)
	ocean.weather.set_wind_from_bearing(90.0)
	ocean.current.speed = 0.0
	if label != "healthy":
		_hit(Shot.Ammo.CHAIN, 12)
		_check(is_equal_approx(captain.sail_condition(), 0.4), "Rig damage")
	if label == "repaired":
		_check(not scene.issue_order(Combat.TARGET_ID, Combat.Order.REPAIR), "Other ship started repair")
		for i in 8:
			_tap(KEY_R)
		_check(job.active == Part.SAILS, "No R job")
	await _frames(150)
	if label == "repaired":
		_snapshot("p20-sails")
		_tap(KEY_R)
	await _frames(89)
	_log_state(label + " at frame 239")
	_check(_items() == Vector3i(0, 1, 1), "Spent early")
	if label == "repaired":
		_check(job.active == Part.SAILS and is_equal_approx(captain.sail_condition(), 0.4), "Early healing")
	await _frames(1)
	_log_state(label + " at frame 240")
	_check(job.active == Part.NONE and plan.stock == baseline, "Duplicate or warehouse write")
	if label == "repaired":
		_check(_items() == Vector3i.ZERO and salvage.used() == 1 and captain.sail_condition() == 1.0, "Sail settlement")
	_tap(KEY_W)
	var impulse := 0.0
	for step in range(1, 601):
		await process_frame
		var bow := ShipAxes.forward_of(ship.global_transform).slide(Vector3.UP).normalized()
		var thrust := ship.last_sail_force.dot(bow)
		impulse += thrust / 60.0
		if step == 180 or step == 600:
			_check(is_equal_approx(ship.last_wind_speed, 10.0), "Unequal wind")
			var speed := ship.horizontal_velocity_through_water_m_s().dot(bow) * KNOTS
			print("%s | %.0f s | %.3f kn | %.1f N | %.1f N s" % [label, step / 60.0, speed, thrust, impulse])
			if step == 600:
				trials[label] = Vector2(speed, impulse)
	_check(captain.health == 240, "Rig repair touched hull")


func _compare() -> void:
	var good: Vector2 = trials.healthy
	var torn: Vector2 = trials.torn
	var fixed: Vector2 = trials.repaired
	_check(torn.x < good.x and torn.y < good.y and torn.x > 0, "No loss of drive")
	_check(absf(fixed.x - good.x) < 0.1 and absf(fixed.y - good.y) < good.y * 0.01, "Drive not restored")


func _hull_run() -> void:
	await _load_supplies(2, 0, 2, true)
	_hit(Shot.Ammo.IRON, 18)
	_hit(Shot.Ammo.FIRE, 1)
	_check(captain.heavy_damage() and job.ceiling_hp() == 168, "Critical hull or default cap")
	for i in 10:
		_tap(KEY_R)
	_check(job.active == Part.HULL, "Hull repair")
	await _frames(188)
	_snapshot("p20-hull")
	await _frames(111)
	_log_state("hull frame 299")
	_check(captain.health == 36 and _items() == Vector3i(2, 0, 2), "Premature debit or fire")
	await _frames(1)
	_log_state("hull frame 300")
	_check(captain.health == 96 and captain.fire != null and _items() == Vector3i(1, 0, 1), "Fire ended or duplicate repair")
	_tap(KEY_G)
	job.hull_limit = 0.60
	_tap(KEY_R)
	await _frames(300)
	_log_state("custom cap")
	_check(captain.health == 144 and _items() == Vector3i.ZERO and job.active == Part.NONE, "Cap overshoot")
	job.hull_limit = 0.5
	_tap(KEY_R)
	_check(captain.health == 144 and job.active == Part.NONE, "Reduced health above cap")
	job.hull_limit = 0.7
	_tap(KEY_R)
	_check(job.active == Part.NONE and not job.notice.is_empty() and plan.stock == baseline, "Borrowed from depot")
	_log_state("no supplies")
	await _frames(3)
	_snapshot("p20-short")
	await _frames(3)
	harbor.port.exit_requested.emit(plan.raid_id, Combat.PLAYER_ID, Port.ROUTE)
	await _frames(5)
	_check(plan.stock.wood == 2 and plan.stock.rope == 2 and plan.stock.salt == 8, "Spent units returned")
	_snapshot("p20-report")
	await _frames(3)


func _interruptions() -> void:
	await _load_supplies(1, 1, 1)
	_hit(Shot.Ammo.CHAIN, 10)
	_hit(Shot.Ammo.IRON, 18)
	_tap(KEY_R)
	_check(job.active == Part.HULL, "Critical hull priority")
	await _frames(299)
	var rope_id: String
	for id in captain.cargo:
		if captain.cargo[id].kind == &"rope":
			rope_id = id
	var rope: Dictionary = captain.cargo[rope_id]
	captain.cargo.erase(rope_id)
	await _frames(1)
	_log_state("rope removed before commit")
	_check(job.active == Part.NONE and captain.health == 60 and job.amount(&"wood") == 1, "Partial debit")
	captain.cargo[rope_id] = rope
	_tap(KEY_R)
	await _frames(120)
	var before := captain.cargo.duplicate(true)
	_hit(Shot.Ammo.IRON, 6)
	await _frames(360)
	_check(job.active == Part.NONE and not job.is_physics_processing() and not job.start(), "Job survived death")
	_check(captain.health == 0 and plan.stock == baseline and salvage.wrecks.size() == 1, "Loss on repair")
	_check(salvage.wrecks.values()[0].crates == before, "Wreck did not keep all unspent units")
	print("sunk during work | HP 0 | unspent crates in one wreck ", before.size())

	await _load_supplies(0, 1, 1)
	_hit(Shot.Ammo.CHAIN, 10)
	_tap(KEY_R)
	await _frames(239)
	harbor.port.exit_requested.emit(plan.raid_id, Combat.PLAYER_ID, Port.ROUTE)
	await _frames(250)
	_check(not job.is_physics_processing() and job.active == Part.NONE and not job.start(), "Job survived exit")
	_check(plan.stock == initial and is_equal_approx(captain.sail_condition(), 0.5), "Late debit after return")
	print("exit at frame 239 | full stock returned | sails %.2f" % captain.sail_condition())


func _patrol() -> void:
	await _load_supplies(0, 0, 0)
	# Move two real wreck crates to the hold. A partially spent crate retains its slot cost.
	_hit_brig()
	await _frames(340)
	wreck = salvage.wrecks.values()[0]
	for id in wreck.crates.keys():
		if wreck.crates[id].kind != &"wood":
			_check(salvage.transfer(wreck, id), "Wreck crate transfer")
	_check(_items() == Vector3i(0, 6, 2) and salvage.used() == 5, "Salvaged stores")
	var patrol := harbor.patrol
	# Set the magazine after the opening pair. Patrol still decides and fires the real salvo.
	patrol.cannon.fire_ammunition = 0
	patrol.cannon.ammunition = 36
	scene.player.freeze = true
	var p := patrol.ship.global_position + Vector3.LEFT * 44
	p.y = scene.player.ocean.global_position.y - 1
	scene.player.global_position = p
	_tap(KEY_W)
	await _frames(120)
	_log_state("patrol chain")
	_check(captain.sail_condition() < 1.0 and captain.health == 240 and patrol.cannon.chain_ammunition == 0, "Patrol rig hit")
	_tap(KEY_R)
	await _frames(240)
	_log_state("salvaged units")
	_check(_items() == Vector3i(0, 5, 1) and salvage.used() == 5 and captain.sail_condition() == 1.0, "Partial crate")
	harbor.port.exit_requested.emit(plan.raid_id, Combat.PLAYER_ID, Port.ROUTE)
	await _frames(6)
	_check(plan.stock.cloth == 9 and plan.stock.rope == 5, "Remainders not returned")
	print("hold cleared | warehouse cloth ", plan.stock.cloth, " rope ", plan.stock.rope)


func _hit_brig() -> void:
	for i in 16:
		shot_id += 1
		var hit := Shot.Impact.new()
		hit.kind = Shot.Kind.HULL
		hit.shot_id = shot_id
		hit.shooter_id = Combat.PLAYER_ID
		hit.target_id = Combat.TARGET_ID
		hit.position = scene.target.global_position
		_check(scene.combat.apply_impact(hit), "Wreck setup")
