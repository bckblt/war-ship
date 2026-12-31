extends SceneTree
## Drive the real viewport, GUI and chase camera. Use --fixed-fps 60.

const Aim := preload("res://combat/broadside_aim.gd")
const SideId := Aim.Broadside
const State := Aim.State
const Combat := preload("res://combat/combat_test.gd")
const LEFT := MOUSE_BUTTON_LEFT
const RIGHT := MOUSE_BUTTON_RIGHT

var scene: Combat
var aim: Aim
var mask := 0
var shots: Array[Dictionary] = []
var failures: Array[String] = []
var menu_presses := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _button(pos: Vector2, index: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = pos
	event.global_position = pos
	event.button_index = index
	event.pressed = down
	var bit := 1 << (index - 1)
	mask = mask | bit if down else mask & ~bit
	event.button_mask = mask
	root.push_input(event, true)


func _move(pos: Vector2, relative := Vector2.ZERO) -> void:
	var event := InputEventMouseMotion.new()
	event.position = pos
	event.global_position = pos
	event.relative = relative
	event.button_mask = mask
	root.push_input(event, true)


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _sea_origin() -> Vector3:
	var p := scene.player.global_position
	p.y = scene.get_node("Ocean").global_position.y
	return p


func _screen(offset: Vector3) -> Vector2:
	return aim.camera.unproject_position(_sea_origin() + offset)


func _click(label: String, offset: Vector3, board: int, state: int) -> void:
	var pos := _screen(offset)
	_check(root.get_visible_rect().has_point(pos), label + " outside viewport")
	_move(pos)
	var before := shots.size()
	_button(pos, LEFT, true)
	_check(not aim.camera._orbit_dragging, label + " started a drag")
	_button(pos, LEFT, false)
	var count := shots.size() - before
	print("%-21s | %-9s | %-12s | %d" % [label, SideId.find_key(aim.side), State.find_key(aim.state), count])
	_check(aim.side == board and aim.state == state, label + " side/state")
	_check(count == int(state == State.READY), label + " request count")
	if count > 0:
		var shot := shots.back() as Dictionary
		_check(shot.actor == Combat.PLAYER_ID and shot.board == board, label + " sender or board")
		_check(shot.point.distance_to(_sea_origin() + offset) < 0.002, label + " ray missed point")


func _capture(name: String) -> void:
	await _frames(3)
	if OS.get_cmdline_user_args().has("--capture") and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var path := "user://p04-%s.jpg" % name
		_check(root.get_texture().get_image().save_jpg(path, 0.94) == OK, path)


func _menu() -> void:
	var button := Button.new()
	button.text = "Menü"
	button.size = Vector2(160, 60)
	button.position = _screen(Vector3.RIGHT * 32.0) - button.size / 2.0
	button.pressed.connect(func(): menu_presses += 1)
	scene.get_node("CombatHUD").add_child(button)
	var pos := button.get_global_rect().get_center()
	_move(pos)
	await _frames(2)
	var before := shots.size()
	_button(pos, LEFT, true)
	_button(pos, LEFT, false)
	_check(aim.state == State.UI and shots.size() == before and menu_presses == 1, "Menu input leaked")
	print("menu over starboard   | %-9s | %-12s | %d | menu %d" %
			[SideId.find_key(aim.side), State.find_key(aim.state), shots.size() - before, menu_presses])
	_button(pos, RIGHT, false)
	_check(aim.state == State.INACTIVE and not aim.camera.orbit_blocked, "Right release over menu")
	_button(pos, RIGHT, true)
	_check(aim.state == State.INACTIVE, "Aiming started over menu")
	_button(pos, RIGHT, false)
	button.free()


func _camera() -> void:
	var cam := aim.camera
	var before := shots.size()
	var pos := _screen(Vector3.RIGHT * 32.0)
	_move(pos)
	var angle := cam._azimuth_deg
	_button(pos, LEFT, true)
	_move(pos, Vector2(-900.0, 0.0))
	_button(pos, LEFT, false)
	_check(shots.size() == before, "Fire without aim")
	_check(is_equal_approx(absf(cam._azimuth_deg - angle), 180.0), "Normal orbit did not resume")
	await _frames(3)
	_check(_screen(Vector3.RIGHT * 32.0).x < _screen(Vector3.ZERO).x, "Camera did not reverse the view")
	pos = _screen(Vector3.RIGHT * 32.0)
	_move(pos)
	_button(pos, RIGHT, true)
	_click("orbit 180 world +X", Vector3.RIGHT * 32.0, SideId.STARBOARD, State.READY)
	_click("orbit 180 world -X", Vector3.LEFT * 32.0, SideId.PORT, State.READY)
	angle = cam._azimuth_deg
	var elevation := cam._elevation_deg
	before = shots.size()
	_move(pos)
	_button(pos, LEFT, true)
	_move(pos + Vector2(100, 40), Vector2(100, 40))
	_move(pos, Vector2(-30, -5))
	_button(pos, LEFT, false)
	_check(shots.size() == before + 1, "Holding left fired extra requests")
	_check(cam._azimuth_deg == angle and cam._elevation_deg == elevation, "Orbit moved during aiming")
	print("orbit while aiming    | azimuth change %.2f | elevation change %.2f | requests %d" %
			[cam._azimuth_deg - angle, cam._elevation_deg - elevation, shots.size() - before])
	var zoom := cam.target_zoom_size
	_button(pos, MOUSE_BUTTON_WHEEL_UP, true)
	_button(pos, MOUSE_BUTTON_WHEEL_UP, false)
	_check(cam.target_zoom_size < zoom and aim.state == State.READY, "Zoom lost while aiming")
	_button(pos, RIGHT, false)
	_button(pos, LEFT, true)
	_check(cam._orbit_dragging, "Drag unavailable after release")
	_button(pos, RIGHT, true)
	_check(not cam._orbit_dragging and cam.orbit_blocked, "Aim did not interrupt drag")
	_button(pos, LEFT, false)
	await _frames(2)
	root.focus_exited.emit()
	_check(aim.state == State.INACTIVE and not cam.orbit_blocked, "Focus loss did not clear aim")
	_check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Pointer not restored")
	_button(pos, RIGHT, false)
	_key(KEY_V, true)
	_key(KEY_V, false)
	await _frames(100)
	_check(is_equal_approx(cam._azimuth_deg, cam._default_azimuth) and cam.target_zoom_size == zoom, "V reset failed")
	print("zoom, drag after aim, interrupt, focus loss, V | azimuth %.2f" % cam._azimuth_deg)


func _turn() -> void:
	# Hold the cursor fixed while steering past the original starboard sector.
	var pos := _screen(Vector3.RIGHT * 28.0)
	_move(pos)
	_button(pos, RIGHT, true)
	_check(aim.state == State.READY and aim.side == SideId.STARBOARD, "Initial starboard bearing")
	_key(KEY_D, true)
	await _frames(120)
	_key(KEY_D, false)
	var heading := 0.0
	for tick in 1500:
		await process_frame
		var forward := scene.player.global_basis * ShipAxes.FORWARD
		heading = atan2(forward.x, -forward.z)
		if rad_to_deg(heading) >= 36.0:
			break
	_check(rad_to_deg(heading) >= 36.0 and aim.state == State.BOW, "Stationary aim did not follow the turn")
	print("sailing turn          | heading %+.2f deg" % rad_to_deg(heading))
	_click("old starboard", Vector3.RIGHT * 28.0, SideId.NONE, State.BOW)
	var beam := Vector3(cos(heading), 0, sin(heading))
	_click("turned starboard", beam * 28.0, SideId.STARBOARD, State.READY)
	_click("turned port", -beam * 28.0, SideId.PORT, State.READY)
	await _capture("port")
	_key(KEY_BACKSPACE, true)
	_key(KEY_BACKSPACE, false)
	await scene_changed
	_check(not is_instance_valid(aim) and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Restart while aiming")
	var fresh := current_scene.get_node("BroadsideAim") as Aim
	_check(fresh.state == State.INACTIVE and not fresh.camera.orbit_blocked, "Aim state leaked across restart")
	_button(Vector2(900, 480), RIGHT, false)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	change_scene_to_file("res://combat/CombatTest.tscn")
	await scene_changed
	scene = current_scene
	aim = scene.get_node("BroadsideAim")
	aim.fire_requested.connect(func(actor, board, point):
		shots.append({"actor": actor, "board": board, "point": point}))
	await _frames(8)
	_key(KEY_W, true)
	_key(KEY_W, false)
	await _frames(210)
	var pos := _screen(Vector3.RIGHT * 42.0)
	_move(pos)
	_button(pos, RIGHT, true)
	await _capture("starboard")
	print("case                  | broadside | state        | requests")
	_click("starboard", Vector3.RIGHT * 42.0, SideId.STARBOARD, State.READY)
	_click("port", Vector3.LEFT * 42.0, SideId.PORT, State.READY)
	_click("bow", Vector3.FORWARD * 28.0, SideId.NONE, State.BOW)
	await _capture("bow")
	_click("stern", Vector3.BACK * 28.0, SideId.NONE, State.STERN)
	_click("outside 65 m", Vector3.RIGHT * 65.0, SideId.STARBOARD, State.OUT_OF_RANGE)
	_click("center", Vector3.ZERO, SideId.NONE, State.TOO_CLOSE)
	_click("range edge", Vector3.LEFT * 60.0, SideId.PORT, State.READY)
	aim.port_half_angle_deg = 10.0
	aim.starboard_range_m = 30.0
	_click("short starboard", Vector3.RIGHT * 42.0, SideId.STARBOARD, State.OUT_OF_RANGE)
	_click("narrow port", Vector3(-35, 0, -10), SideId.NONE, State.BOW)
	_click("normal port range", Vector3.LEFT * 42.0, SideId.PORT, State.READY)
	_click("normal stbd angle", Vector3(22, 0, -7), SideId.STARBOARD, State.READY)
	aim.port_half_angle_deg = 25.0
	aim.starboard_range_m = 60.0
	await _menu()
	await _camera()
	await _turn()
	unload_current_scene()
	await _frames(5)
	if failures.is_empty():
		print("PASS P04 | total valid requests ", shots.size())
	else:
		for message in failures:
			push_error(message)
	quit(0 if failures.is_empty() else 1)
