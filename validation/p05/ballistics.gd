extends "res://validation/p04/aim_scenario.gd"
## Reuse P04's viewport input helpers. Run at 60 Hz with --fixed-fps 60.

const Launcher := preload("res://combat/cannon.gd")
const Shot := preload("res://combat/iron_shot.gd")
const Kind := Shot.Kind

var cannon: Launcher
var impacts: Array[Shot.Impact] = []
var launches := 0
var mean_y: float
var live_water := true
var plate: StaticBody3D


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	change_scene_to_file("res://combat/CombatTest.tscn")
	await scene_changed
	scene = current_scene
	aim = scene.get_node("BroadsideAim")
	cannon = scene.get_node("Cannon")
	# Keep these individual trajectory checks isolated from P06's full salvos.
	cannon.reload_seconds = 1.0
	cannon.fired.connect(func(_ball): launches += 1)
	cannon.impacted.connect(_on_impact)
	mean_y = _sea_origin().y
	await _frames(5)
	_key(KEY_W, true)
	_key(KEY_W, false)
	await _frames(210)

	# Real mouse presses, real gun mesh transforms, the current ocean and the Brig collider.
	_fire_at(_sea_origin() + Vector3.FORWARD * 25.0)
	_check(launches == 0 and cannon.get_child_count() == 0, "Invalid bow request fired")
	await _broadside("default", 42.0, 32.0, Kind.HULL)
	await _broadside("near", -20.0, 32.0, Kind.HULL)
	await _broadside("short", 56.0, 18.0, Kind.WATER)
	_check(launches == 3, "Expected exactly three launches through the P04 input")
	live_water = false
	await _controlled_trials()
	unload_current_scene()
	await _frames(6)
	if failures.is_empty():
		print("PASS P05 | ", impacts.size(), " unique contacts | no shots left")
	else:
		for message in failures:
			push_error(message)
	quit(0 if failures.is_empty() else 1)


func _fire_at(point: Vector3) -> void:
	var pos := aim.camera.unproject_position(point)
	_move(pos)
	_button(pos, RIGHT, true)
	_button(pos, LEFT, true)
	_button(pos, LEFT, false)
	_button(pos, RIGHT, false)


func _broadside(label: String, distance: float, speed: float, kind: int) -> void:
	if label != "default":
		scene.target.global_position = _sea_origin() + Vector3.RIGHT * distance + Vector3.DOWN
		await _frames(3)
	var point := scene.target.global_position + Vector3.UP
	cannon.ammunition = 1
	cannon.muzzle_speed = speed
	var before := launches
	_fire_at(point)
	if launches != before + 1 or cannon.get_child_count() != 1:
		_check(false, label + " expected one ball")
		return
	var ball := cannon.get_child(0) as Shot
	var local := scene.player.to_local(ball.start)
	var expected := Vector3(-signf(distance) * 4.685, 4.388, -1.291)
	_check(local.distance_to(expected) < 0.005, label + " wrong muzzle")
	_check(absf(ball.velocity.length() - speed) < 0.001, "Wrong launch speed")
	print(label, " | muzzle local ", local, " | velocity ", ball.velocity)
	var hit := await _track(label, ball, kind, Combat.TARGET_ID if kind == Kind.HULL else &"")
	if kind == Kind.WATER and hit != null:
		var shortfall := point.x - hit.position.x
		_check(shortfall > 4.0, "Water hit was not short of the target")
		print("shortfall to target center %.3f m" % shortfall)


func _on_impact(hit: Shot.Impact) -> void:
	for old in impacts:
		_check(old.shot_id != hit.shot_id, "Duplicate contact")
	impacts.append(hit)
	if live_water and hit.kind == Kind.WATER:
		var t: float = scene.get_node("Ocean").ocean_time
		var surface := scene.player._surface_height_at(hit.position, t)
		print("live water Y %.5f | contact Y %.5f" % [surface, hit.position.y])
		_check(absf(hit.position.y - surface) < 0.03, "Missed live wave surface")


func _track(label: String, ball: Shot, kind: int, target: StringName = &"") -> Shot.Impact:
	var id := ball.get_instance_id()
	var before := impacts.size()
	var ticks := 0
	var velocity := ball.velocity
	var start := ball.start
	while is_instance_valid(ball) and ticks < 400:
		await process_frame
		ticks += 1
		if is_instance_valid(ball) and not ball.is_queued_for_deletion():
			var p := start + velocity * ball.age + Vector3.DOWN * 4.905 * ball.age * ball.age
			_check(p.distance_to(ball.global_position) < 0.001, label + " ballistic path mismatch")
			if label == "default" and ticks == 35:
				_snapshot("flight")
	await _frames(4)
	var gone := not is_instance_valid(ball) and cannon.get_child_count() == 0
	var count := impacts.size() - before
	var hit: Shot.Impact = impacts.back() if count > 0 else null
	var result := "EXPIRED"
	if hit != null:
		result = "%s | %s -> %s | %s" % [Kind.find_key(hit.kind), hit.shooter_id, hit.target_id, hit.position]
		_check(hit.shot_id == id and hit.shooter_id == Combat.PLAYER_ID, label + " identity")
		_check(hit.target_id == target and hit.kind == kind, label + " wrong first contact")
	print("%s | shot %d | %s | frames %d | contacts %d | removed %s" % [label, id, result, ticks, count, gone])
	_check(gone and count == int(kind >= 0), label + " lifetime or count")
	if live_water:
		_snapshot(label)
		await _frames(90)
	return hit


func _snapshot(label: String) -> void:
	if OS.get_cmdline_user_args().has("--capture") and DisplayServer.get_name() != "headless":
		RenderingServer.frame_post_draw.connect(func():
			var path := "user://p05-%s.jpg" % label
			_check(root.get_texture().get_image().save_jpg(path, 0.95) == OK, path)
		, CONNECT_ONE_SHOT)


func _flat(_p: Vector3) -> float:
	return mean_y


func _probe(start: Vector3, velocity: Vector3, lifetime := 1.0, height: Callable = _flat) -> Shot:
	var shot := Launcher.BALL.instantiate() as Shot
	cannon.add_child(shot)
	shot.launch(scene.player, start, velocity, 9.81, lifetime, height)
	shot.impacted.connect(_on_impact)
	return shot


func _controlled_trials() -> void:
	# A two-centimeter hull proxy and a flat surface isolate same-tick contact order.
	plate = StaticBody3D.new()
	plate.set_meta(&"combat_id", &"test_plate")
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.02, 12.0, 3.0)
	collider.shape = shape
	plate.add_child(collider)
	scene.add_child(plate)
	var origin := _sea_origin() + Vector3.FORWARD * 65.0 + Vector3.UP * 2.0
	plate.global_position = origin + Vector3.RIGHT * 7.0
	await _frames(2)
	var hit := await _track("thin", _probe(origin, Vector3.RIGHT * 1200), Kind.HULL, &"test_plate")
	if hit != null:
		_check(absf(hit.position.x - origin.x - 6.99) < 0.002, "Thin hull entry point")
	var crossing := Vector3(720, -240, 0)
	await _track("water first", _probe(origin, crossing), Kind.WATER)
	plate.global_position = origin + Vector3.RIGHT * 4.0
	await _frames(2)
	await _track("hull first", _probe(origin, crossing), Kind.HULL, &"test_plate")
	plate.queue_free()
	await _frames(2)
	var crest := func(p: Vector3) -> float: return mean_y + maxf(0.0, 3.0 - absf(p.x - origin.x - 6.0))
	await _track("crest", _probe(origin, Vector3.RIGHT * 720, 1.0, crest), Kind.WATER)

	# A control ray must hit the shooter before testing its explicit exclusion.
	var inside := scene.player.to_global(Vector3(-3.7, 2.0, 0))
	var outward := (scene.player.global_basis * ShipAxes.STARBOARD).normalized()
	var ray := PhysicsRayQueryParameters3D.create(inside, inside + outward * 5.0)
	ray.hit_from_inside = true
	var body := scene.player.get_world_3d().direct_space_state.intersect_ray(ray)
	_check(body.get("collider") == scene.player, "Self-hit control ray missed shooter")
	scene.target.global_position = inside + outward * 18.0 + Vector3.DOWN
	await _frames(2)
	await _track("inside shooter", _probe(inside, outward * 100.0), Kind.HULL, Combat.TARGET_ID)
	await _track("timeout", _probe(origin, Vector3(10, 10, 0), 0.08), -1)
