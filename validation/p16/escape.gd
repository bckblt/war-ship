extends "res://validation/p11/lighthouse.gd"

const Helm := Harbor.Merchant.Helm
var pilot: Harbor.Merchant
var boat: BaseShip
var start: int
var visits: Array[int] = []


func _here() -> Vector2:
	return Helm.xz(boat.global_position)


func _approach(dir: Vector2, distance: float) -> void:
	var p := _here() + dir * distance
	scene.player.global_position = Vector3(p.x, scene.player.ocean.global_position.y - 1.0, p.y)


func _log(label: String) -> void:
	print("%5.2f %s | %s | range %.2f | course %s | speed %.2f | target %s %.2f m | retries %d" % [
		(Engine.get_physics_frames() - start) / 60.0, label, "flee" if pilot.fleeing else "route",
		_here().distance_to(Helm.xz(scene.player.global_position)), pilot.escape_course.snapped(Vector2.ONE * 0.01),
		boat.horizontal_speed_through_water_m_s(), "AB"[pilot.target], _here().distance_to(pilot.marks[pilot.target]), pilot.retries])


func _run() -> void:
	await _begin()
	pilot = harbor.merchant
	boat = pilot.ship
	pilot.passed.connect(func(mark, _d): visits.append(mark))
	start = Engine.get_physics_frames()
	scene.player.freeze = true
	var center := _screen(Vector3.ZERO)
	for i in 7:
		_button(center, MOUSE_BUTTON_WHEEL_DOWN, true)
		_button(center, MOUSE_BUTTON_WHEEL_DOWN, false)
	var cannon := scene.get_node("Cannon")
	cannon.ammunition = 0
	cannon.chain_ammunition = 0
	cannon.fire_ammunition = 0
	_approach(Helm.bow_of(boat), 48.0)
	await _frames(12)
	_log("empty")
	_check(not pilot.fleeing, "No loaded guns")
	cannon.ammunition = 36
	cannon.chain_ammunition = 12
	cannon.fire_ammunition = 12
	await _frames(3)
	_log("bow")
	_check(pilot.fleeing and pilot.escape_course.dot(-Helm.bow_of(boat)) > 0.0, "Bow threat")
	var first := pilot.escape_course
	await _frames(362)
	_log("slow turn")
	_check(pilot.retries >= 1 and pilot.escape_course != first, "No retry")
	for d in [55, 52, 65, 72]:
		_approach(-Helm.bow_of(boat), d)
		await _frames(60)
		_log("stern")
		_check(pilot.fleeing, "Oscillation")
	_snapshot("p16-stern")
	await _frames(3)
	_approach(Vector2.RIGHT, 104)
	await _frames(239)
	_check(pilot.fleeing, "Early return")
	await _frames(2)
	_log("clear")
	_check(not pilot.fleeing and pilot.target == 0, "Route lost")
	var hit := Shot.Impact.new()
	hit.kind = Shot.Kind.HULL
	hit.shot_id = 901
	hit.shooter_id = Combat.PLAYER_ID
	hit.target_id = pilot.ID
	hit.position = boat.global_position
	_check(scene.combat.apply_impact(hit) and pilot.fleeing, "Damage outside detection")
	_log("hit")
	var wind := Helm.wind_at(boat)
	print("wind velocity direction ", wind)
	_approach(wind, 45)
	await _frames(2)
	var from := _here()
	_log("headwind")
	_check(pilot.escape_course.dot(wind) > -0.61 and pilot.escape_course.dot(-wind) > 0, "Into wind")
	_snapshot("p16-wind")
	for i in 5:
		await _frames(240)
		_log("wind")
		_check(pilot.fleeing, "Left early")
	print("20 s evasion displacement %.2f m" % _here().distance_to(from))
	_check(_here().distance_to(from) > 20 and boat.horizontal_speed_through_water_m_s() > 1.0, "Stuck")
	_approach(Vector2.RIGHT, 110)
	await _frames(241)
	_log("rejoin")
	_check(not pilot.fleeing and pilot.target == 1 and visits.is_empty(), "Backtracking")
	var distance := _here().distance_to(pilot.marks[1])
	for i in 10:
		await _frames(240)
		_log("return")
		if not visits.is_empty():
			break
	_check(_here().distance_to(pilot.marks[1]) < distance - 15, "No return progress")
	_check(visits == [1], "Missed B")
	await _finish("P16 | bow, stern, damage, wind, cooldown, rejoined B")
