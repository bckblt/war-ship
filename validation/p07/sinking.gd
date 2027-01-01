extends "res://validation/p04/aim_scenario.gd"
## Use the real F3, P04 viewport inputs, P06 batteries and P05 impact signals.

const Battle := preload("res://combat/hull_combat.gd")
const Shot := preload("res://combat/iron_shot.gd")
const Cannon := preload("res://combat/cannon.gd")
const Sinking := preload("res://combat/sinking.gd")
const PLAYER := Combat.PLAYER_ID
const BRIG := Combat.TARGET_ID

var cannon: Cannon
var losses: Array[Battle.Loss] = []
var health: Array[int] = []
var salvos: Array[int] = []
var hull_contacts := 0
var water_contacts := 0


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	_rules()
	change_scene_to_file("res://combat/CombatTest.tscn")
	await scene_changed
	scene = current_scene
	cannon = scene.get_node("Cannon")
	aim = scene.get_node("BroadsideAim")
	scene.combat.sunk.connect(func(loss): losses.append(loss))
	cannon.salvo_fired.connect(func(_side, balls): salvos.append(balls.size()))
	cannon.impacted.connect(_contact)
	scene.combat.damaged.connect(_damage)
	await _sail_and_sink()
	await _player_loss()
	unload_current_scene()
	await _frames(6)
	if failures.is_empty():
		print("PASS P07 | one loss per ship | no targetable wreck | restart clean")
	else:
		for message in failures:
			push_error(message)
	quit(0 if failures.is_empty() else 1)


func _impact(id: int, shooter: StringName, target_id: StringName, kind := Shot.Kind.HULL) -> Shot.Impact:
	var hit := Shot.Impact.new()
	hit.shot_id = id
	hit.shooter_id = shooter
	hit.kind = kind
	hit.target_id = target_id
	return hit


func _rules() -> void:
	var battle := Battle.new()
	root.add_child(battle)
	for id in [PLAYER, BRIG, &"second_captain"]:
		var body := StaticBody3D.new()
		body.set_meta(&"combat_id", id)
		battle.add_child(body)
		battle.register(body, Battle.Source.BOT if id == BRIG else Battle.Source.PLAYER, 20)
	var hull := battle.hulls[BRIG]
	var results: Array[Battle.Loss] = []
	battle.sunk.connect(func(loss): results.append(loss))
	_check(hull.health == hull.maximum and not hull.heavy_damage(), "Full health")
	for invalid in [_impact(1, PLAYER, BRIG, Shot.Kind.WATER), _impact(2, PLAYER, BRIG, Shot.Kind.OBSTACLE),
			_impact(3, BRIG, BRIG), _impact(4, &"unknown", BRIG), _impact(5, PLAYER, &"unknown")]:
		_check(not battle.apply_impact(invalid), "Invalid impact")
	var first := _impact(6, PLAYER, BRIG)
	_check(battle.apply_impact(first) and not battle.apply_impact(first), "Replay not rejected")
	_check(hull.health == 10 and battle.damage_by_shot.size() == 1, "Duplicate damage")
	var tick := Engine.get_physics_frames()
	_check(battle.apply_impact(_impact(7, &"second_captain", BRIG)), "Exact damage")
	_check(not battle.apply_impact(_impact(8, PLAYER, BRIG)), "Second lethal impact")
	_check(Engine.get_physics_frames() == tick and results.size() == 1 and hull.health == 0, "Same-tick losses")
	var last := battle.damage_by_shot[7]
	_check(last.first_attacker_id == PLAYER and last.attacker_id == &"second_captain", "Attribution")
	print("rules | 20 -> 10 -> 0 | invalid + duplicate rejected | same tick lethal hits 2 | losses ",
			results.size(), " | first ", last.first_attacker_id, " | final ", last.attacker_id)
	battle.free()


func _damage(damage: Battle.Damage) -> void:
	if damage.ship_id == BRIG:
		health.append(damage.remaining)
		_check(damage.source == Battle.Source.PLAYER and damage.first_attacker_id == PLAYER, "Player source")
		_check(damage.amount == 10, "Iron damage")


func _contact(hit: Shot.Impact) -> void:
	if hit.kind == Shot.Kind.HULL:
		hull_contacts += 1
	elif hit.kind == Shot.Kind.WATER:
		water_contacts += 1


func _angle(point: Vector3) -> float:
	var bow := ShipAxes.forward_of(scene.player.global_transform)
	bow.y = 0.0
	var offset := point - _sea_origin()
	return rad_to_deg(atan2(offset.dot(bow), offset.dot(bow.cross(Vector3.UP))))


func _fire(point: Vector3) -> void:
	var pos := aim.camera.unproject_position(point)
	_move(pos)
	if not (mask & MOUSE_BUTTON_MASK_RIGHT):
		_button(pos, RIGHT, true)
	_button(pos, LEFT, true)
	_button(pos, LEFT, false)
	_button(pos, RIGHT, false)


func _ray_hits_brig(position: Vector3) -> bool:
	var center := position + Vector3.UP * 2.0
	var ray := PhysicsRayQueryParameters3D.create(center + Vector3.LEFT * 10.0, center + Vector3.RIGHT * 10.0)
	var result := scene.get_world_3d().direct_space_state.intersect_ray(ray)
	return not result.is_empty()


func _sail_and_sink() -> void:
	# The P07 empty-hold fixture predates the P08 sample cargo.
	scene.target_hull.cargo.clear()
	# Place the fixed Brig ahead of the starboard arc only once, before opening sails.
	scene.target.global_position += Vector3.FORWARD * 27.0
	var start := scene.target.global_position
	var point := start
	point.y = _sea_origin().y
	var aim_point := point + Vector3.RIGHT * 2.0
	await _frames(15)
	var origin := _sea_origin()
	var angle := _angle(point)
	_check(angle > 25.0 and _ray_hits_brig(start), "Start outside arc with live collider")
	_check(scene.target_hull.health == 160 and scene.player_hull.health == 240, "Full hulls")
	health.append(scene.target_hull.health)
	_fire(point)
	_check(salvos.is_empty() and cannon.ammunition == 72, "Bow shot")
	var center := _screen(Vector3.ZERO)
	_button(center, MOUSE_BUTTON_WHEEL_DOWN, true)
	_button(center, MOUSE_BUTTON_WHEEL_DOWN, false)
	_key(KEY_W, true)
	_key(KEY_W, false)
	var begin := Engine.get_physics_frames()
	while _angle(point) > 16.0 and Engine.get_physics_frames() - begin < 1200:
		if _angle(point) <= 23.0:
			var pos := aim.camera.unproject_position(aim_point)
			if aim.state == State.INACTIVE:
				_button(pos, RIGHT, true)
			_move(pos)
		await process_frame
	var travel := origin.distance_to(_sea_origin())
	_check(travel > 8.0 and absf(_angle(point)) <= 25.0, "Failed to sail into range")
	print("under sail | bearing from beam %.2f -> %.2f deg | travel %.2f m | %.2f s" % [
			angle, _angle(point), travel, (Engine.get_physics_frames() - begin) / 60.0])
	# Take in sail to hold the angle. Aim at the far half of the hull on the mean-water plane.
	_key(KEY_S, true)
	_key(KEY_S, false)
	_check(aim.state == State.READY and aim.side == SideId.STARBOARD, "Acquired starboard")
	_fire(aim_point)
	await _frames(96)
	print("first salvo | HP ", health, " | ammo ", cannon.ammunition)
	_check(scene.target_hull.health == 160 - 10 * hull_contacts and hull_contacts + water_contacts == 12, "First salvo")
	_check(scene.target_hull.heavy_damage(), "Heavy damage")
	_snapshot("heavy")
	await _frames(333)
	_button(aim.camera.unproject_position(aim_point), RIGHT, true)
	for i in 55:
		_move(aim.camera.unproject_position(aim_point))
		await process_frame
	print("second bearing %.2f deg | ammo %d" % [_angle(point), cannon.ammunition])
	_fire(aim_point)
	await _frames(95)
	print("second salvo | HP ", health, " | salvos ", salvos, " | ammo ", cannon.ammunition)
	_check(salvos == [12, 12] and cannon.ammunition == 48, "Two real broadsides")
	_check(health == range(160, -1, -10), "Hull sequence")
	_check(losses.size() == 1 and not scene.target_hull.afloat(), "Single Brig loss")
	if losses.size() != 1:
		return
	var loss := losses[0]
	_check(loss.ship_id == BRIG and loss.position.is_equal_approx(start), "Loss location")
	_check(loss.cargo.is_empty() and loss.raid_id == scene.combat.get_instance_id(), "Loss payload")
	_check(not _ray_hits_brig(start) and not scene.get_node("CombatHUD/TargetTag").visible, "Still targetable")
	_check(not scene.combat.apply_impact(_impact(90, PLAYER, BRIG)), "Late shot")
	_snapshot("breach")
	await _frames(105)
	_check(is_instance_valid(scene.target) and scene.target.global_position.y < start.y - 2.0, "Hull not sinking")
	_snapshot("sinking")
	await _frames(ceili(Sinking.DURATION * 60) - 90)
	_check(not is_instance_valid(scene.target) and not _ray_hits_brig(start), "Brig not removed")
	_check(losses.size() == 1 and scene.combat.damage_by_shot.size() == 16, "Post-loss damage")
	_check(cannon.get_child_count() == 0 and water_contacts + hull_contacts == 24, "Shot cleanup")
	print("Brig | loss count ", losses.size(), " | hull ", hull_contacts, " | water ", water_contacts,
			" | removed ", not is_instance_valid(scene.target), " | targetable ", _ray_hits_brig(start))
	_snapshot("clear")
	await _frames(3)


func _player_loss() -> void:
	_key(KEY_BACKSPACE, true)
	_key(KEY_BACKSPACE, false)
	await scene_changed
	scene = current_scene
	aim = scene.get_node("BroadsideAim")
	cannon = scene.get_node("Cannon")
	await _frames(12)
	losses.clear()
	scene.combat.sunk.connect(func(loss): losses.append(loss))
	var original := {"test_crate": {"kind": &"cloth", "units": 3, "space": 2}}
	scene.player_hull.cargo = original
	var pos := _screen(Vector3.RIGHT * 30)
	_move(pos)
	_button(pos, RIGHT, true)
	var start := scene.player.global_position
	var hit := _impact(91, BRIG, PLAYER)
	hit.position = start + Vector3.RIGHT * 4.0
	scene.combat.iron_damage = 999
	cannon.impacted.emit(hit)
	cannon.impacted.emit(_impact(92, BRIG, PLAYER))
	original["test_crate"].units = 0
	_check(losses.size() == 1 and scene.player_hull.health == 0, "Player overkill")
	if losses.size() == 1:
		var loss := losses[0]
		_check(loss.cargo[&"test_crate"].units == 3 and loss.position.is_equal_approx(start), "Cargo snapshot")
		_check(loss.final_hit.amount == 240 and loss.final_hit.source == Battle.Source.BOT, "Bot attribution")
		_check(loss.final_hit.first_attacker_id == BRIG and loss.ship_id == PLAYER, "Player loss identity")
	aim.fire_requested.emit(PLAYER, SideId.STARBOARD, start + Vector3.RIGHT * 42)
	_button(pos, LEFT, true)
	_button(pos, LEFT, false)
	_button(pos, RIGHT, false)
	for order in Combat.Order.values():
		_check(not scene.issue_order(PLAYER, order, 1.0), "Order after player loss")
	_check(cannon.ammunition == 72 and cannon.get_child_count() == 0 and aim.state == State.INACTIVE, "Post-loss firing")
	await _frames(ceili(Sinking.DURATION * 60) + 12)
	_check(not is_instance_valid(scene.player) and root.get_camera_3d() != null, "Missing final view")
	_check(losses.size() == 1 and scene.combat.damage_by_shot.size() == 1, "Multiple player losses")
	print("player | 240 - 999 -> ", scene.player_hull.health, " | losses ", losses.size(),
			" | removed ", not is_instance_valid(scene.player), " | ammo ", cannon.ammunition)
	_key(KEY_BACKSPACE, true)
	_key(KEY_BACKSPACE, false)
	await scene_changed
	await _frames(12)
	var fresh := current_scene as Combat
	_check(fresh.player_hull.health == 240 and fresh.target_hull.health == 160 and fresh.combat.damage_by_shot.is_empty(), "Restart")


func _snapshot(label: String) -> void:
	if OS.get_cmdline_user_args().has("--capture") and DisplayServer.get_name() != "headless":
		RenderingServer.frame_post_draw.connect(func():
			var path := "user://p07-%s.jpg" % label
			_check(root.get_texture().get_image().save_jpg(path, 0.95) == OK, path)
		, CONNECT_ONE_SHOT)
