extends SceneTree
## Standalone integration test. Use --fixed-fps 60 so each input lasts a known number of ticks.

const Combat := preload("res://combat/combat_test.gd")
const BATTLE := "res://combat/CombatTest.tscn"
const MAIN := "res://main.tscn"
const HZ := 60
var port_trial := false
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check(Engine.physics_ticks_per_second == HZ and Engine.time_scale == 1.0, "Expected 60 Hz")
	node_added.connect(_configure)
	await _trial(1, 42.0, KEY_D)
	port_trial = true
	await _trial(-1, 52.0, KEY_A)
	await _main_scene()
	unload_current_scene()
	for frame in 5:
		await process_frame
	if failures.is_empty():
		print("PASS P03")
	else:
		for message in failures:
			push_error(message)
	quit(0 if failures.is_empty() else 1)


func _configure(node: Node) -> void:
	# The second trial simulates changing the two Inspector fields, including on reload.
	if node is Combat and port_trial:
		node.target_side = -1
		node.target_distance_m = 52.0
	if node.scene_file_path == MAIN and DisplayServer.get_name() == "headless":
		node.get_node("Ocean").wave_mode = OceanWater.WaveMode.GERSTNER


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(code: Key) -> void:
	_key(code, true)
	_key(code, false)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame
	var ocean := current_scene.get_node("Ocean") as OceanWater
	if count >= 4 * HZ and ocean.wave_mode == OceanWater.WaveMode.FFT:
		var spray := ocean._spray
		_check(is_instance_valid(spray), "Missing spray")
		if is_instance_valid(spray):
			var offset := ocean.follow_target.global_position - spray.global_position
			_check(Vector2(offset.x, offset.z).length() < 0.4, "Spray lost the moving ship")


func _capture() -> void:
	var path := "user://p03-port.jpg" if port_trial else "user://p03-starboard.jpg"
	_check(root.get_texture().get_image().save_jpg(path, 0.94) == OK, "Failed to save " + path)


func _check_player(ship: BaseShip) -> void:
	_check(current_scene.get_node("NavigationHUD").ship == ship, "Navigation HUD not bound")
	_check(current_scene.get_node("Ocean").follow_target == ship, "Ocean not bound")
	var cameras := 0
	for camera in current_scene.find_children("*", "Camera3D", true, false):
		if camera.get_viewport() == root:
			cameras += 1
	_check(cameras == 1 and root.get_camera_3d() == ship.get_node("ChaseCamera"), "Wrong gameplay camera")
	_check(get_nodes_in_group(&"hull_water_masks").size() == (2 if current_scene is Combat else 1),
			"Stale or missing hull mask")


func _check_spawn(scene: Combat, side: int, distance: float) -> void:
	var player := scene.player
	var target := scene.target
	_check_player(player)
	_check(player.scene_file_path == "res://ship/tiers/Tier3Corvette.tscn", "Expected F3")
	_check(player.get_meta(&"combat_id") == Combat.PLAYER_ID and target.get_meta(&"combat_id") == Combat.TARGET_ID
			and Combat.PLAYER_ID != Combat.TARGET_ID, "Bad ship identities")
	_check(target.get_node("ShipModel").is_visible_in_tree()
			and not target.find_children("*", "MeshInstance3D", true, false).is_empty(), "Missing brig")
	_check(target.find_children("*", "Camera3D", true, false).is_empty()
			and target.find_children("*Controller", "", true, false).is_empty(), "Target has player components")
	var offset := target.global_position - player.global_position
	var expected := player.global_basis * ShipAxes.STARBOARD * side * distance
	_check(offset.distance_to(expected) < 0.01, "Unexpected target offset %s" % offset)
	_check(player.sail_controller.target_stage == 0 and player.sail_controller.stages.size() == 4
			and player.anchor_controller.state == AnchorController.State.STOWED
			and player.rudder_controller.angle_deg == 0.0, "Unexpected initial controls")


func _trial(side: int, distance: float, turn: Key) -> void:
	change_scene_to_file(BATTLE)
	await scene_changed
	var scene := current_scene as Combat
	_check_spawn(scene, side, distance)
	var ship := scene.player
	var start := ship.global_transform
	var target := scene.target
	var fixed := target.global_transform
	var camera := root.get_camera_3d()
	await _ticks(2)
	var ray := PhysicsRayQueryParameters3D.create(ship.global_position + Vector3.UP * 2.0,
			target.global_position + Vector3.UP * 2.0)
	ray.exclude = [ship.get_rid()]
	var hit := ship.get_world_3d().direct_space_state.intersect_ray(ray)
	_check(hit.get("collider") == target, "Beam ray missed the target hull")
	for order in Combat.Order.values():
		_check(not scene.issue_order(Combat.TARGET_ID, order, 1.0), "Target accepted an order")
	_check(not scene.issue_order(&"unknown", Combat.Order.OPEN_SAILS), "Unknown actor accepted an order")
	for code in [KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6]:
		_tap(code)
		_check(scene.get_node("ShipBody") == ship, "F-key replaced the combat player")
	_tap(KEY_W)
	await _ticks(5 * HZ)
	if OS.get_cmdline_user_args().has("--capture") and DisplayServer.get_name() != "headless":
		RenderingServer.frame_post_draw.connect(_capture, CONNECT_ONE_SHOT)
	_check(ship.sail_controller.target_stage == 1 and not ship.sail_controller.transitioning, "W failed")
	_tap(KEY_X)
	_check(ship.anchor_controller.state == AnchorController.State.STOWED, "Anchor dropped with sails open")
	_key(turn, true)
	await _ticks(2 * HZ)
	_key(turn, false)
	await _ticks(8 * HZ)
	var angle := ship.rudder_controller.angle_deg
	var bow := ShipAxes.forward_of(ship.global_transform)
	var heading := rad_to_deg(atan2(bow.x, -bow.z))
	var travel := ship.global_position - start.origin
	var moved := Vector2(travel.x, travel.z).length()
	_check(moved > 10.0 and angle * side > 5.0 and heading * side > 1.0, "Sailing or turning failed")
	_tap(KEY_S)
	await _ticks(4 * HZ)
	_check(not ship.sail_controller.transitioning and ship.sail_controller.target_stage == 0, "S failed")
	_tap(KEY_X)
	await _ticks(7 * HZ)
	_check(ship.anchor_controller.state == AnchorController.State.HOLDING, "X did not reach HOLDING")
	_tap(KEY_W)
	_check(ship.sail_controller.target_stage == 0, "Anchor failed to lock sails")
	_check(target.global_transform == fixed, "Target moved")
	_check_player(ship)
	print("%s %.0f m | %s | rudder %+.2f deg | heading %+.2f deg | travel %.2f m | anchor %s | target drift %.3f m"
			% ["starboard" if side > 0 else "port", distance, OS.get_keycode_string(turn), angle, heading, moved,
			AnchorController.State.keys()[ship.anchor_controller.state], target.global_position.distance_to(fixed.origin)])
	_tap(KEY_BACKSPACE)
	await scene_changed
	_check(not is_instance_valid(target) and not is_instance_valid(ship) and not is_instance_valid(camera),
			"Previous scene survived restart")
	_check_spawn(current_scene, side, distance)
	_check(current_scene.target.global_transform == fixed, "Target failed to reset")
	print("Backspace | target position ", current_scene.target.global_position, " | player ", current_scene.player.global_position)


func _main_scene() -> void:
	change_scene_to_file(MAIN)
	await scene_changed
	_check(not current_scene.has_node("Target"), "Combat target in main scene")
	for index in [0, 2, 1, 0]:
		var info: Dictionary = ShipSwitcherHUD.SHIPS[index]
		_tap(info.key)
		var ship := current_scene.get_node("ShipBody") as BaseShip
		_check(ship.scene_file_path == info.scene, "Main ship selection failed")
		_check_player(ship)
		_tap(KEY_W)
		await _ticks(4 * HZ)
		_check(ship.sail_controller.target_stage == 1 and not ship.sail_controller.transitioning, "Main W failed")
		_check(ship.linear_velocity.length() > 0.1, "Main ship stationary")
		print("main | F%d | %s | stage %d" % [index + 1, info.id, ship.sail_controller.target_stage])
