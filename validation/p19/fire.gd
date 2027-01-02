extends "res://validation/p11/lighthouse.gd"
## Three real salvos, simultaneous fires and controlled shore/expiry cases.
const Gun := preload("res://combat/cannon.gd")
const PLAYER := Combat.PLAYER_ID
const BRIG := Combat.TARGET_ID
var started: int
var gun: Gun
var impacts: Array[Shot.Impact] = []
var ticks := {}
var ignited := {}
var expected_burns: int


func _run() -> void:
	await _salvos()
	if failures.is_empty():
		await _two_fires()
	unload_current_scene()
	await _frames(6)
	if failures.is_empty():
		await _owners()
	await _finish("P19 | 3 lockers | immutable salvos | bounded fire | G | sink | attribution | shore | expiry")


func _clock() -> int:
	return Engine.get_physics_frames() - started


func _fire_event(hull: Battle.Hull) -> void:
	if hull.fire != null:
		ignited[hull.ship_id] = _clock()
	print("%.3f s | " % (_clock() / 60.0), hull.ship_id, " | ", "ignited" if hull.fire != null else "out", " | HP ", hull.health)


func _damage_event(d: Battle.Damage) -> void:
	if not d.burn_tick:
		return
	if not ticks.has(d.ship_id):
		ticks[d.ship_id] = []
	var samples: Array = ticks[d.ship_id]
	samples.append(_clock())
	var expected: int = ignited[d.ship_id] + 120 * samples.size()
	_check(_clock() == expected, "Tick spacing %s %d != %d" % [d.ship_id, _clock(), expected])
	print("%.3f s | " % (_clock() / 60.0), d.ship_id, " | burn ", d.amount, " | HP ", d.remaining,
			" | ", d.attacker_id, " ", Battle.Source.keys()[d.source])


func _contact(hit: Shot.Impact) -> void:
	if impacts.is_empty():
		print("%.3f s | first contact " % (_clock() / 60.0), Shot.Ammo.keys()[hit.ammo], " | ", Shot.Kind.keys()[hit.kind])
	impacts.append(hit)


func _shoot(key: Key, expected: Shot.Ammo, stock: Vector3i) -> void:
	impacts.clear()
	_tap(key)
	_fire_at(_sea_origin() + Vector3.RIGHT * 42)
	var counts := Vector3i(gun.ammunition, gun.chain_ammunition, gun.fire_ammunition)
	print("%.3f s | salvo " % (_clock() / 60.0), Shot.Ammo.keys()[expected], " | iron chain fire ", counts)
	_check(counts == stock, "Separate lockers")
	if key == KEY_3:
		await _frames(15)
		_snapshot("p19-flight")
		await _frames(2)
	_tap(KEY_1 if key == KEY_3 else KEY_3)
	_fire_at(_sea_origin() + Vector3.RIGHT * 42)
	_check(gun.total_rounds() == stock.x + stock.y + stock.z, "Selection bypassed reload")
	await _frames(110)
	_check(not impacts.is_empty(), "No contact")
	for hit in impacts:
		_check(hit.ammo == expected, "In-flight type changed")


func _salvos() -> void:
	await _open_dock()
	_press_button("fire_more")
	_press_button("iron_more")
	_check(plan.rounds() == 72 and plan.draft.fire == 24 and plan.draft.iron == 36, "Magazine limit")
	_snapshot("p19-dock")
	await _frames(3)
	await _embark()
	gun = scene.get_node("Cannon") as Gun
	gun.impacted.connect(_contact)
	scene.combat.damaged.connect(_damage_event)
	scene.combat.fire_changed.connect(_fire_event)
	scene.combat.sunk.connect(func(loss): losses.append(loss))
	for i in 3:
		_button(_screen(Vector3.ZERO), MOUSE_BUTTON_WHEEL_DOWN, true)
		_button(_screen(Vector3.ZERO), MOUSE_BUTTON_WHEEL_DOWN, false)
	await _frames(20)
	started = Engine.get_physics_frames()
	await _shoot(KEY_1, Shot.Ammo.IRON, Vector3i(24, 12, 24))
	await _frames(375)
	var brig := scene.target_hull
	var hp := brig.health
	_check(hp < 160 and hp >= 30 and brig.fire == null and impacts.size() == 12, "Iron salvo")
	await _shoot(KEY_2, Shot.Ammo.CHAIN, Vector3i(24, 0, 24))
	await _frames(375)
	_check(brig.health == hp and brig.sail_condition() < 1.0 and brig.fire == null and impacts.size() == 12, "Chain salvo")
	expected_burns = ceili(float(hp) / scene.combat.fire_damage)
	print("brig HP after iron and chain ", hp, " | lethal tick ", expected_burns)
	await _shoot(KEY_3, Shot.Ammo.FIRE, Vector3i(24, 0, 12))
	_check(brig.fire != null and brig.health == hp, "Must ignite without immediate damage")
	if brig.fire != null:
		_check(brig.fire.ticks_left == 6, "Fire was not capped")
		print("brig pending ", brig.fire.ticks_left, " | first tick still due at %.3f s" % ((ignited[BRIG] + 120) / 60.0))


func _hit(id: int, attacker: StringName, victim: StringName, ammo := Shot.Ammo.FIRE) -> Shot.Impact:
	var hit := Shot.Impact.new()
	hit.kind = Shot.Kind.HULL
	hit.shot_id = id
	hit.shooter_id = attacker
	hit.target_id = victim
	hit.ammo = ammo
	return hit


func _two_fires() -> void:
	var captain := scene.player_hull
	var brig := scene.target_hull
	var hit := _hit(19, BRIG, PLAYER)
	_check(scene.combat.apply_impact(hit) and not scene.combat.apply_impact(hit), "Replayed ignition")
	_check(not scene.issue_order(BRIG, Combat.Order.EXTINGUISH), "Remote extinguish")
	await _frames(60)
	_check(captain.fire != null and captain.fire.ticks_left == 4, "Duplicate extended fire")
	_check(scene.combat.apply_impact(_hit(20, Harbor.Patrol.ID, PLAYER)), "Second fire hit")
	_check(captain.fire.ticks_left == 5 and captain.fire.attacker_id == BRIG, "Lost ignition owner")
	print("%.3f s | second hit | captain pending %d | %.2f s remaining" % [_clock() / 60.0, captain.fire.ticks_left, captain.fire.remaining()])
	await _frames(78)
	_snapshot("p19-burning")
	await _frames(5)
	_check(captain.health == 228 and brig.fire != null, "Concurrent burn")
	_tap(KEY_G)
	_tap(KEY_G)
	_check(captain.fire == null and brig.fire != null, "G extinguished wrong ship")
	await _frames(6)
	_snapshot("p19-out")
	await _frames(630)
	_check(impacts.size() == 12 and gun.total_rounds() == 36, "Final salvo")
	for impact in impacts:
		_check(impact.ammo == Shot.Ammo.FIRE, "Late impact changed")
	_check(captain.health == 228 and ticks.get(PLAYER, []).size() == 1, "Damage after G")
	_check(brig.health == 0 and brig.fire == null and ticks.get(BRIG, []).size() == expected_burns, "Damage after sinking")
	_check(losses.size() == 1 and salvage.wrecks.size() == 1, "Duplicate loss or wreck")
	if losses.size() == 1:
		_check(losses[0].final_hit.burn_tick and losses[0].final_hit.attacker_id == PLAYER, "Loss owner")
	print("%.3f s | captain HP %d | losses %d | wrecks %d" % [_clock() / 60.0, captain.health, losses.size(), salvage.wrecks.size()])
	harbor.port.exit_requested.emit(plan.raid_id, PLAYER, Port.ROUTE)
	await _frames(5)
	print("warehouse iron chain fire ", Vector3i(plan.stock.iron, plan.stock.chain, plan.stock.fire))
	_check(plan.stock.iron == 84 and plan.stock.chain == 24 and plan.stock.fire == 12 and gun.total_rounds() == 0, "Settlement")
	_snapshot("p19-report")
	await _frames(3)


func _owners() -> void:
	var battle := Battle.new()
	root.add_child(battle)
	var sunk: Array[Battle.Loss] = []
	battle.sunk.connect(func(loss): sunk.append(loss))
	battle.damaged.connect(_damage_event)
	battle.fire_changed.connect(_fire_event)
	for id in [&"bot", &"rival", &"trader", &"pvp", &"expiry", &"direct"]:
		var body := StaticBody3D.new()
		body.set_meta(&"combat_id", id)
		battle.add_child(body)
		battle.register(body, Battle.Source.BOT if id == &"bot" else Battle.Source.PLAYER, 100 if id == &"expiry" else 10)
	var trader := battle.hulls[&"trader"]
	var pvp := battle.hulls[&"pvp"]
	var expiry := battle.hulls[&"expiry"]
	# Opposite sources refresh both fires. A prior iron impact belongs to a different owner.
	_check(battle.apply_impact(_hit(1, &"bot", &"trader")), "Bot fire")
	_check(battle.apply_impact(_hit(2, &"rival", &"pvp")), "Player fire")
	_check(battle.apply_impact(_hit(3, &"rival", &"expiry", Shot.Ammo.IRON)), "Earlier attacker")
	_check(battle.apply_impact(_hit(4, &"bot", &"expiry")), "Normal fire")
	_check(battle.apply_impact(_hit(5, &"bot", &"direct")), "Pre-sink fire")
	await _frames(60)
	trader.shore_action = true
	pvp.shore_action = true
	_check(battle.apply_impact(_hit(6, &"rival", &"trader")), "Extend bot fire")
	_check(battle.apply_impact(_hit(7, &"bot", &"pvp")), "Extend PvP fire")
	_check(battle.apply_impact(_hit(8, &"rival", &"bot", Shot.Ammo.IRON)), "Sink shooter")
	_check(battle.apply_impact(_hit(9, &"rival", &"direct", Shot.Ammo.IRON)), "Sink by iron")
	battle.hulls[&"bot"].body.queue_free()
	await _frames(62)
	_check(trader.health == 1 and pvp.health == 0 and sunk.size() == 3, "Current activity / fire owner")
	if sunk.size() == 3:
		_check(sunk.back().final_hit.attacker_id == &"rival" and sunk.back().final_hit.source == Battle.Source.PLAYER, "PvP ownership")
	trader.shore_action = false
	await _frames(122)
	_check(trader.health == 0 and sunk.size() == 4, "Protection after trade")
	if sunk.size() == 4:
		_check(sunk.back().final_hit.attacker_id == &"bot" and sunk.back().final_hit.source == Battle.Source.BOT, "Bot ownership")
	await _frames(300)
	_check(not ticks.has(&"direct") and sunk.size() == 4, "Fire survived direct loss")
	_check(expiry.health == 42 and expiry.fire == null and ticks.get(&"expiry", []).size() == 4, "Natural expiry")
	print("shore bot 1 HP then 0 | PvP lethal | shooter removed | normal expiry 4 ticks | direct sink 0 ticks")
	battle.free()
