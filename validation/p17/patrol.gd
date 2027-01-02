extends "res://validation/p11/lighthouse.gd"

const Patrol := Harbor.Patrol
const Helm := Patrol.Helm
const Action := Patrol.State
var guard: Patrol
var gun: Patrol.Cannon
var events: Array[int] = []
var began: int
var first_bow: Vector2
var sent_at: Dictionary = {}


func _run() -> void:
	await _front()
	if failures.is_empty():
		await _sides()
	await _finish("P17 | turn, zone, two batteries, blockers, reload, shore, retreat")


func _start() -> void:
	await _begin()
	guard = harbor.patrol
	gun = guard.cannon
	events.clear()
	sent_at.clear()
	began = Engine.get_physics_frames()
	scene.player.freeze = true
	gun.salvo_fired.connect(_salvo)
	var center := _screen(Vector3.ZERO)
	for i in 6:
		_button(center, MOUSE_BUTTON_WHEEL_DOWN, true)
		_button(center, MOUSE_BUTTON_WHEEL_DOWN, false)


func _offset() -> Vector2:
	return Helm.xz(scene.player.global_position - guard.ship.global_position)


func _at(offset: Vector2) -> void:
	var p := Helm.xz(guard.ship.global_position) + offset
	scene.player.global_position = Vector3(p.x, scene.player.ocean.global_position.y - 1, p.y)


func _salvo(side: int, balls: Array) -> void:
	var tick := Engine.get_physics_frames()
	var angle := rad_to_deg(Helm.bow_of(guard.ship).angle_to(_offset()))
	var bank := gun.battery(side)
	print("fire %.2f s | %s | bearing %.2f | %.2f m | %d balls | reload %.2f | stock %d" % [
		(tick - began) / 60.0, SideId.find_key(side), angle, _offset().length(), balls.size(), bank.remaining, gun.total_rounds()])
	_check(absf(angle - side * 90) <= 25.001 and _offset().length() <= 60.001 and _offset().length() >= 6, "Arc/range")
	_check(scene.player.global_position.is_finite() and guard.tracking and not guard.hull.heavy_damage(), "Invalid target")
	_check(tick - sent_at.get(side, -1000) >= 480 and is_equal_approx(bank.remaining, 8.0), "Reload")
	_check(balls.size() == 12 and balls[0].shooter_id == Patrol.ID, "Wrong battery")
	sent_at[side] = tick
	_check(balls[0].ammo == (Shot.Ammo.FIRE if events.size() == 1 else Shot.Ammo.IRON), "Patrol ammunition order")
	events.append(side)
	_check(gun.total_rounds() == 72 - events.size() * 12, "Stock")


func _record(label: String) -> void:
	print("%s | %s | range %.2f | zone %.2f | shots %d | ammo %d | HP %d" % [
		label, Action.keys()[guard.state], _offset().length(), guard.center.distance_to(Helm.xz(scene.player.global_position)),
		events.size(), gun.total_rounds(), scene.player_hull.health])


func _front() -> void:
	await _start()
	_at(Vector2(1, -82))
	first_bow = Helm.bow_of(guard.ship)
	await _frames(120)
	_record("bow")
	_check(guard.state == Action.APPROACH and events.is_empty(), "Approach")
	await _frames(660)
	_record("close bow")
	_check(events.is_empty(), "Fired through bow")
	for tick in 1600:
		if not events.is_empty():
			break
		await process_frame
	_record("turned")
	var turned := absf(rad_to_deg(first_bow.angle_to(Helm.bow_of(guard.ship))))
	print("turn %.2f deg" % turned)
	_check(turned > 20 and events.size() == 1, "No physical turn")
	_snapshot("p17-turn")
	await _frames(95)
	_check(scene.player_hull.health < 240 and scene.player_hull.first_attacker_id == Patrol.ID, "Missing real damage")
	var mark := guard.marks[guard.target]
	var before := mark.distance_to(Helm.xz(guard.ship.global_position))
	_at(Vector2.RIGHT * 112)
	await _frames(5)
	_record("left zone")
	_check(not guard.tracking and guard.state == Action.GUARD, "Lost target")
	await _frames(480)
	var after := mark.distance_to(Helm.xz(guard.ship.global_position))
	print("return route mark %.2f -> %.2f m" % [before, after])
	_check(after < before - 5 and events.size() == 1, "No route return")


func _sides() -> void:
	await _start()
	_at(Vector2.LEFT * 74)
	await _frames(10)
	_record("out of range")
	_check(events.is_empty() and guard.tracking, "Range limit")
	var old := scene.target.global_position
	_at(Vector2.LEFT * 48)
	scene.target.global_position = guard.ship.global_position + Vector3.LEFT * 24
	await _frames(30)
	_record("friendly")
	_check(guard.state == Action.BLOCKED and gun.total_rounds() == 72, "Friendly fire")
	_snapshot("p17-friend")
	await _frames(5)
	var block := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4, 30, 40)
	shape.shape = box
	block.add_child(shape)
	scene.add_child(block)
	block.global_position = scene.target.global_position
	scene.target.global_position = old
	await _frames(15)
	_record("solid")
	_check(guard.state == Action.BLOCKED and events.is_empty(), "Solid obstacle")
	block.queue_free()
	await _frames(6)
	_check(events == [SideId.PORT], "Port")
	await _frames(100)
	# Start the shore action before the second, incendiary broadside.
	port.trading = true
	_at(Vector2.RIGHT * 48)
	await _frames(6)
	_record("two banks")
	_check(events == [SideId.PORT, SideId.STARBOARD] and guard.state == Action.RELOAD, "Independent banks")
	_check(not gun.port.is_ready() and not gun.starboard.is_ready(), "Concurrent reload")
	await _frames(110)
	_check(events.size() == 2 and guard.state == Action.RELOAD, "Reload leaked")
	_at(Vector2.LEFT * 45)
	for i in 370:
		if events.size() == 3:
			break
		await process_frame
	_check(events.size() == 3 and events.back() == SideId.PORT, "No reloaded salvo")
	scene.player_hull.health = mini(scene.player_hull.health, 10)
	await _frames(110)
	_record("shore")
	_check(scene.player_hull.health == 1, "Shore protection")
	_check(scene.player_hull.fire != null, "Patrol failed to ignite target")
	_tap(KEY_G)
	port.trading = false
	guard.hull.health = 72
	_at(Vector2.RIGHT * 48)
	await _frames(100)
	_record("heavy")
	_check(guard.state == Action.RETREAT and not guard.tracking and events.size() == 3, "Retreat")
