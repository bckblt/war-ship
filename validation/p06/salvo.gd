extends "res://validation/p04/aim_scenario.gd"
## Drive both batteries through viewport input at 60 Hz. No timer or stock resets between salvos.

const Cannon := preload("res://combat/cannon.gd")
const Shot := preload("res://combat/iron_shot.gd")
const PORT := SideId.PORT
const STBD := SideId.STARBOARD

var cannon: Cannon
var hud: Panel
var status: Label
var launched: Array[Shot] = []
var contacted: Dictionary[int, int] = {}
var salvos: Array[int] = []
var start_tick: int
var cursor_pos: Vector2
var target: Vector3
var pending_side: Aim.Broadside
var expected_stock: int
var requests := 0


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	change_scene_to_file("res://combat/CombatTest.tscn")
	await scene_changed
	scene = current_scene
	aim = scene.get_node("BroadsideAim")
	cannon = scene.get_node("Cannon")
	hud = scene.get_node("CombatHUD/SalvoHUD")
	status = scene.get_node("CombatHUD/BroadsideOverlay/Status")
	_check(cannon.ammunition == 72 and cannon.reload_seconds == 8.0, "Default balance")
	cannon.ammunition = 29
	cannon.fired.connect(_on_shot)
	cannon.salvo_fired.connect(_on_salvo)
	cannon.impacted.connect(_on_impact)
	aim.fire_requested.connect(func(_id, _side, _point): requests += 1)
	await _frames(12)
	_check(hud.get_script() != null and hud.visible and root.get_visible_rect().encloses(hud.get_global_rect()), "HUD missing")
	_check(not hud.get_global_rect().intersects(scene.get_node("NavigationHUD").get_child(0).get_global_rect()), "HUD covers navigation")
	_check(cannon.port.guns.size() == 12 and cannon.starboard.guns.size() == 12, "Battery sizes")
	aim.fire_requested.emit(Combat.TARGET_ID, PORT, _sea_origin())
	aim.fire_requested.emit(Combat.PLAYER_ID, SideId.NONE, _sea_origin())
	_check(cannon.ammunition == 29 and launched.is_empty(), "Invalid source or side")
	_point(PORT)
	_button(cursor_pos, RIGHT, true)
	await _frames(3)
	_check(status.text.contains("12 top"), "Full preview")
	_move(hud.get_global_rect().get_center())
	await _frames(2)
	var before := requests
	_button(aim.cursor, LEFT, true)
	_button(aim.cursor, LEFT, false)
	_check(requests == before and aim.state == State.UI, "HUD click leaked")
	_point(PORT)
	await _frames(3)

	start_tick = Engine.get_physics_frames()
	print("tick |  time | action                | port s | stbd s | fired | stock | delta")
	_press("port", PORT, 12, 8.0, 0.0)
	_press("double click", PORT, 0, 8.0, 0.0)
	await _at(45)
	_check(status.text.contains("doluyor"), "Reload hint")
	_press("port reloading", PORT, 0, 7.25, 0.0)
	_point(STBD)
	await _at(90)
	_check(status.text.contains("12 top"), "Other side ready")
	_press("starboard", STBD, 12, 6.5, 8.0)
	_press("double click", STBD, 0, 6.5, 8.0)
	await _at(113)
	_snapshot("salvo")
	await _at(135)
	_press("starboard reloading", STBD, 0, 5.75, 7.25)
	_button(cursor_pos, RIGHT, false)
	await _at(174)
	_check(hud.visible and not status.is_visible_in_tree(), "Timers after leaving aim")
	_snapshot("contacts")
	await _at(175)
	_point(PORT)
	_button(cursor_pos, RIGHT, true)
	await _at(479)
	_press("one tick early", PORT, 0, 1.0 / 60.0, 91.0 / 60.0)
	await _at(480)
	_check(cannon.salvo_size(PORT) == 5 and cannon.salvo_size(STBD) == 0, "Independent readiness")
	await _at(483)
	_check(status.text.contains("5 top") and not status.text.contains("12 top"), "Partial preview")
	print("preview | ", status.text)
	_snapshot("partial")
	await _at(486)
	_press("last five", PORT, 5, 8.0, 1.4)
	_point(STBD)
	await _at(575)
	_check(status.text.contains("Gülle yok"), "Empty hint")
	_press("empty", STBD, 0, 391.0 / 60.0, 0.0)
	_press("empty repeat", STBD, 0, 391.0 / 60.0, 0.0)
	_snapshot("empty")
	await _at(576)
	_button(cursor_pos, RIGHT, false)
	await _at(605)
	_check(salvos == [12, 12, 5], "Unexpected salvo sizes")
	_check(contacted.size() == 29 and cannon.get_child_count() == 0, "Contacts or cleanup")
	var hits := contacted.values().count(Shot.Kind.HULL)
	var splashes := contacted.values().count(Shot.Kind.WATER)
	_check(hits > 0 and hits + splashes == 29, "Brig and water contacts")
	print("salvos ", salvos, " | distinct contacts ", contacted.size(), " | hull ", hits,
			" | water ", splashes, " | remaining shots ", cannon.get_child_count())

	_key(KEY_BACKSPACE, true)
	_key(KEY_BACKSPACE, false)
	await scene_changed
	await _frames(12)
	var fresh := current_scene.get_node("Cannon") as Cannon
	_check(fresh.ammunition == 72 and fresh.salvo_size(PORT) == 12 and fresh.salvo_size(STBD) == 12, "Restart state")
	if DisplayServer.get_name() != "headless":
		_check(WaterHeight.fft_has_snapshot(), "No FFT samples after restart")
		print("restart | fresh FFT snapshot ", WaterHeight.fft_has_snapshot())
	unload_current_scene()
	await _frames(6)
	if failures.is_empty():
		print("PASS P06 | independent reloads | stock 29 -> 0 | restart 72")
	else:
		for message in failures:
			push_error(message)
	quit(0 if failures.is_empty() else 1)


func _at(tick: int) -> void:
	while Engine.get_physics_frames() - start_tick < tick:
		await process_frame
	_check(Engine.get_physics_frames() - start_tick == tick, "Skipped tick %d" % tick)


func _point(side: Aim.Broadside) -> void:
	target = _sea_origin() + Vector3.RIGHT * (42.0 * side)
	cursor_pos = aim.camera.unproject_position(target)
	_move(cursor_pos)


func _press(label: String, side: Aim.Broadside, count: int, port: float, starboard: float) -> void:
	_point(side)
	pending_side = side
	var stock := cannon.ammunition
	expected_stock = stock - count
	var before := requests
	launched.clear()
	_button(cursor_pos, LEFT, true)
	_button(cursor_pos, LEFT, false)
	var tick := Engine.get_physics_frames() - start_tick
	print("%4d | %5.2f | %-21s | %6.3f | %6.3f | %5d | %5d | %d" % [
			tick, tick / 60.0, label, cannon.port.remaining, cannon.starboard.remaining,
			launched.size(), cannon.ammunition, cannon.ammunition - stock])
	_check(requests == before + 1 and aim.side == side, label + " input")
	_check(launched.size() == count and cannon.ammunition == expected_stock, label + " ammo")
	_check(absf(cannon.port.remaining - port) < 0.0001, label + " port timer")
	_check(absf(cannon.starboard.remaining - starboard) < 0.0001, label + " starboard timer")
	if count > 0:
		_validate_pattern(side, count)


func _on_shot(shot: Shot) -> void:
	_check(cannon.ammunition == expected_stock and cannon.salvo_size(pending_side) == 0, "Reservation before launch")
	launched.append(shot)


func _on_salvo(side: Aim.Broadside, balls: Array) -> void:
	_check(side == pending_side and balls == launched, "Salvo signal")
	salvos.append(balls.size())


func _validate_pattern(side: Aim.Broadside, count: int) -> void:
	var remaining: Array[int] = []
	remaining.assign(range(1, 13) if count == 12 else [4, 5, 6, 7, 8])
	var prefix := "Cannon_Port_" if side == PORT else "Cannon_Starboard_"
	var center := Vector3.ZERO
	for shot in launched:
		var found := false
		for number in remaining:
			var gun := scene.player.find_child(prefix + str(number), true, false) as MeshInstance3D
			var muzzle := gun.global_transform * Vector3(0, 0.5913, -0.9984)
			if muzzle.distance_to(shot.start) < 0.001:
				remaining.erase(number)
				found = true
				break
		_check(found and shot.shooter_id == Combat.PLAYER_ID, "Missing or repeated muzzle")
		_check(absf(shot.velocity.length() - 32.0) < 0.001, "Launch speed")
		var vy := shot.velocity.y
		var time := (vy + sqrt(vy * vy + 19.62 * (shot.start.y - target.y))) / 9.81
		center += shot.position_at(time)
	_check(remaining.is_empty() and (center / count).distance_to(target) < 0.005, "Pattern center")


func _on_impact(hit: Shot.Impact) -> void:
	_check(not contacted.has(hit.shot_id), "Duplicate impact")
	_check(hit.kind != Shot.Kind.HULL or hit.target_id == Combat.TARGET_ID, "Self hit")
	contacted[hit.shot_id] = hit.kind


func _snapshot(label: String) -> void:
	if OS.get_cmdline_user_args().has("--capture") and DisplayServer.get_name() != "headless":
		RenderingServer.frame_post_draw.connect(func():
			var path := "user://p06-%s.jpg" % label
			_check(root.get_texture().get_image().save_jpg(path, 0.95) == OK, path)
		, CONNECT_ONE_SHOT)
