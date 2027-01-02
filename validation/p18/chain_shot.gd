extends "res://validation/p11/lighthouse.gd"
## Real shots in Harbor, then a controlled condition comparison on the P02 rig.
const MAIN := preload("res://main.tscn")
const Gun := preload("res://combat/cannon.gd")
const KNOTS := 3600.0 / 1852.0
var hits: Array[Shot.Impact] = []
var samples := {}


func _run() -> void:
	await _salvos()
	unload_current_scene()
	await _frames(6)
	if failures.is_empty():
		for scenario in ["healthy", "damaged", "repaired"]:
			await _launch_trial(scenario)
		_compare()
	await _finish("P18 | distinct stock | rig only | F1 F3 | launch, assist, recovery")


func _salvos() -> void:
	await _open_dock()
	_press_button("fire_less")
	_check(plan.stock.chain == 36 and plan.draft.chain == 12, "Chain stock")
	_press_button("chain_more")
	_press_button("iron_more")
	_press_button("chain_more")
	_check(plan.draft.iron == 48 and plan.draft.chain == 24, "Shared capacity")
	_press_button("iron_less")
	_snapshot("p18-load")
	await _frames(4)
	await _embark()
	var gun := scene.get_node("Cannon") as Gun
	var f1 := Harbor.Merchant.Helm.spawn(scene, "Schooner", 0, &"schooner", Harbor.Merchant.Helm.xz(scene.player.global_position) + Vector2.LEFT * 42, PI)
	var schooner := scene.combat.register(f1, Battle.Source.BOT, 100)
	gun.impacted.connect(func(hit): hits.append(hit))
	for i in 3:
		_button(_screen(Vector3.ZERO), MOUSE_BUTTON_WHEEL_DOWN, true)
		_button(_screen(Vector3.ZERO), MOUSE_BUTTON_WHEEL_DOWN, false)
	await _frames(20)
	_check(gun.ammunition == 36 and gun.chain_ammunition == 24 and plan.stock.chain == 12, "Loaded")
	_tap(KEY_2)
	_fire_at(_sea_origin() + Vector3.RIGHT * 42)
	_check(gun.selected == Shot.Ammo.CHAIN and gun.chain_ammunition == 12 and gun.ammunition == 36, "Chain debit")
	await _frames(12)
	_snapshot("p18-flight")
	_tap(KEY_1)
	_fire_at(_sea_origin() + Vector3.RIGHT * 42)
	_check(gun.ammunition == 36, "Changing type reset reload")
	await _frames(108)
	_snapshot("p18-rig")
	await _frames(200)
	_report_hits(scene.target_hull)
	_check(scene.target_hull.health == 160 and scene.target_hull.sail_condition() < 1, "Brig rig")
	await _frames(3)
	hits.clear()
	_tap(KEY_2)
	_fire_at(_sea_origin() + Vector3.LEFT * 42)
	await _frames(320)
	_report_hits(schooner)
	_check(schooner.health == 100 and f1.modifiers.sail_condition() < 1, "F1")
	_check(gun.chain_ammunition == 0 and gun.ammunition == 36, "Separate lockers")
	_check(not scene.combat.damage_by_shot.is_empty(), "No damage")
	# Reuse a real contact with a different region and type. Its ID remains spent.
	for hit in hits:
		if hit.kind == Shot.Kind.RIG:
			hit.kind = Shot.Kind.HULL
			hit.ammo = Shot.Ammo.IRON
			_check(not scene.combat.apply_impact(hit) and schooner.health == 100, "Duplicate damage")
			break
	harbor.port.exit_requested.emit(plan.raid_id, Combat.PLAYER_ID, Port.ROUTE)
	await _frames(4)
	_check(plan.stock.chain == 12 and plan.stock.iron == 96, "Chain settlement")
	_snapshot("p18-report")
	await _frames(3)


func _report_hits(hull: Battle.Hull) -> void:
	var rig := 0
	_check(hits.size() == 12, "Not all contacts")
	for hit in hits:
		_check(hit.ammo == Shot.Ammo.CHAIN, "Mid-flight change")
		if hit.kind == Shot.Kind.RIG and hit.target_id == hull.ship_id:
			rig += 1
	_check(rig > 0 and is_equal_approx(hull.sail_condition(), 1.0 - rig * 0.05), "Rig accounting")
	print(hull.ship_id, " | rig ", rig, "/", hits.size(), " | HP ", hull.health, " | condition %.2f" % hull.sail_condition())


func _launch_trial(label: String) -> void:
	await physics_frame
	var world := MAIN.instantiate()
	var ocean := world.get_node("Ocean") as OceanWater
	if DisplayServer.get_name() == "headless":
		ocean.wave_mode = OceanWater.WaveMode.GERSTNER
	var weather := WeatherManager.new()
	weather.automatic_weather_enabled = false
	weather.procedural_wind_enabled = false
	weather.gusts_enabled = false
	weather.regional_wind_enabled = false
	ocean.add_child(weather)
	ocean.weather = weather
	root.add_child(world)
	weather.set_preset(WeatherManager.Preset.NORMAL, true)
	weather.set_wind_from_bearing(90.0)
	ocean.current.speed = 0.0
	_tap(KEY_F3)
	var ship := world.get_node("ShipBody") as BaseShip
	var aero := ship.get_node("SailAerodynamics")
	var sim := Battle.new()
	world.add_child(sim)
	var source := StaticBody3D.new()
	world.add_child(source)
	source.set_meta(&"combat_id", &"firing_ship")
	ship.set_meta(&"combat_id", Combat.PLAYER_ID)
	sim.register(source, Battle.Source.BOT, 100)
	var hull := sim.register(ship, Battle.Source.PLAYER, 240)
	if label != "healthy":
		for i in 12:
			var hit := Shot.Impact.new()
			hit.kind = Shot.Kind.RIG
			hit.ammo = Shot.Ammo.CHAIN
			hit.shot_id = i + 1
			hit.shooter_id = &"firing_ship"
			hit.target_id = Combat.PLAYER_ID
			hit.position = ship.global_position + Vector3.UP * 15
			_check(sim.apply_impact(hit), "Controlled volley")
		_check(is_equal_approx(ship.modifiers.sail_condition(), 0.4), "F3 rig condition")
		if label == "repaired":
			ship.modifiers.set_sail_condition(1.0)
	_check(hull.health == 240, "F3 hull damage")
	_tap(KEY_W)
	samples[label] = {}
	var impulse := 0.0
	for tick in range(1, 901):
		await physics_frame
		var bow := ShipAxes.forward_of(ship.global_transform).slide(Vector3.UP).normalized()
		var speed := ship.horizontal_velocity_through_water_m_s().dot(bow) * KNOTS
		var drive := ship.last_sail_force.dot(bow)
		var extra: float = aero.last_extra_drive_n
		impulse += drive / 60.0
		if tick not in [180, 600, 900]:
			continue
		_check(is_equal_approx(ship.last_wind_speed, 10.0), "Wind")
		samples[label][tick] = Vector3(speed, drive - extra, extra)
		print("F3 %s | %d s | condition %.2f | HP %d | main %.2f N | assist %.2f N | total %.2f N | %.6f kn" % [
			label, tick / 60, hull.sail_condition(), hull.health, drive - extra, extra, drive, speed])
	samples[label].impulse = impulse
	print(label, " | 15 s impulse %.2f N s" % impulse)
	if label == "repaired":
		await _fixed_conditions(ship)
	world.free()


func _fixed_conditions(ship: BaseShip) -> void:
	# Same wind, trim, heading and zero speed for all three readings.
	ship.freeze = true
	ship.linear_velocity = Vector3.ZERO
	ship.angular_velocity = Vector3.ZERO
	ship.get_node("AutomaticTrim").set_physics_process(false)
	for i in 4:
		await physics_frame
	var aero := ship.get_node("SailAerodynamics")
	var full := Vector2.ZERO
	for condition in [1.0, 0.4, 0.0, 1.0]:
		ship.modifiers.set_sail_condition(condition)
		await physics_frame
		var bow := ShipAxes.forward_of(ship.global_transform).slide(Vector3.UP).normalized()
		var force := Vector2(ship.last_sail_force.dot(bow) - aero.last_extra_drive_n, aero.last_extra_drive_n)
		if full.is_zero_approx():
			full = force
			_check(full.x > 1000 and full.y > 1000, "No assist reference")
		print("fixed | %.2f | sail %.2f N | assist %.2f N" % [condition, force.x, force.y])
		_check(force.distance_to(full * condition) < 0.2, "Condition applied more or less than once")
	ship.modifiers.set_sail_condition(-1)
	_check(ship.modifiers.sail_condition() == 0.0, "Negative condition")
	ship.modifiers.set_sail_condition(2)
	_check(ship.modifiers.sail_condition() == 1.0, "Over-repair")


func _compare() -> void:
	# The launch curve eases off at speed. Compare cumulative drive as well as the
	# main sail term, since the two ships have different speeds by the same tick.
	_check(samples.damaged.impulse < samples.healthy.impulse, "No loss of impulse")
	_check(absf(samples.healthy.impulse - samples.repaired.impulse) < 0.01 * samples.healthy.impulse, "Impulse after repair")
	for tick in [180, 600, 900]:
		var good: Vector3 = samples.healthy[tick]
		var torn: Vector3 = samples.damaged[tick]
		var fixed: Vector3 = samples.repaired[tick]
		_check(torn.x < good.x and torn.y < good.y, "Damaged speed or thrust")
		_check(absf(fixed.x - good.x) < 0.1, "Failed repair")
		if tick == 180:
			_check(torn.z < good.z and torn.z > 0, "Assist unchanged")
		if DisplayServer.get_name() == "headless" and tick != 180:
			_check(absf(good.x - (5.0 if tick == 600 else 6.0)) < 0.01, "P02 baseline")
