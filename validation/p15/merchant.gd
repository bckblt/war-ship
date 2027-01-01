extends "res://validation/p11/lighthouse.gd"

const Pilot := Harbor.Merchant
var pilot: Pilot
var trader: BaseShip
var start_tick: int
var marks: Array[int] = []
var stages: Array[int] = []
var contacts: Array[String] = []
var direction: String


func _run() -> void:
	for reverse in [false, true]:
		await _sail(reverse)
		if not failures.is_empty():
			break
	if failures.is_empty():
		await _wreck()
	await _finish("P15 | merchant owns helm | two marks both ways | player W S A D X isolated")


func _sail(reverse: bool) -> void:
	await _open_dock()
	harbor.reverse_merchant_route = reverse
	direction = "south" if reverse else "north"
	marks.clear()
	stages.clear()
	contacts.clear()
	start_tick = Engine.get_physics_frames()
	await _embark()
	pilot = harbor.merchant
	trader = pilot.ship
	pilot.passed.connect(_pass)
	pilot.sails.transition_started.connect(func(stage, _closing): stages.append(stage))
	trader.contact_monitor = true
	trader.max_contacts_reported = 8
	trader.body_entered.connect(func(body): contacts.append(body.name))
	var start := trader.global_position
	print(direction, " | captain ", Combat.PLAYER_ID, " | controller ", pilot.name, " | ", Pilot.ID,
		" | start ", start, " | marks ", pilot.marks, " | wind ", trader.last_wind_speed, " m/s")
	_check(trader != scene.player and trader.ocean == scene.player.ocean and trader.ocean.follow_target == scene.player, "Ocean binding")
	_check(trader.find_children("*", "Camera3D", true, false).is_empty() and trader.find_children("*", "CanvasLayer", true, false).is_empty(), "NPC view")
	_check(root.get_camera_3d() == scene.player.get_node("ChaseCamera") and scene.get_node("NavigationHUD").ship == scene.player, "Player view")
	_check(not trader.rudder_controller.is_physics_processing() and not pilot.sails.is_processing_unhandled_key_input()
		and not trader.anchor_controller.is_processing_unhandled_key_input(), "Keyboard listeners")
	_check(pilot.hull.source == Combat.HullCombat.Source.BOT and pilot.hull.ship_id == Pilot.ID, "Identity")
	for order in Combat.Order.values():
		_check(not scene.issue_order(Pilot.ID, order, 1.0), "Player steered a bot")
	var center := _screen(Vector3.ZERO)
	for i in 8:
		_button(center, MOUSE_BUTTON_WHEEL_DOWN, true)
		_button(center, MOUSE_BUTTON_WHEEL_DOWN, false)
	await _orders()
	var peak_torque := 0.0
	var peak_force := 0.0
	while not pilot.arrived and _seconds() < 95:
		peak_torque = maxf(peak_torque, absf(trader.last_rudder_yaw_torque))
		peak_force = maxf(peak_force, trader.last_sail_force.length())
		await process_frame
	print(direction, " | stages from 3 ", stages, " | peak sail N %.1f | peak rudder Nm %.1f | contacts " % [peak_force, peak_torque], contacts)
	_check(marks == ([1, 0] if reverse else [0, 1]), "Mark order")
	_check(peak_force > 1000 and peak_torque > 1000 and start.distance_to(trader.global_position) > 85.0, "Missing propulsion or steering")
	_check(stages == [2, 1, 2, 3, 2, 1, 0], "Approach and furl")
	await _frames(570)
	print("anchor after arrival ", Anchor.keys()[trader.anchor_controller.state], " | position ", trader.global_position)
	_check(trader.anchor_controller.state == Anchor.HOLDING and contacts.is_empty(), "Arrival or collision")
	_check(harbor.state == Harbor.State.AT_SEA and scene.target_hull.afloat(), "Unexpected exit")


func _orders() -> void:
	_tap(KEY_W)
	_check(scene.player.sail_controller.target_stage == 1 and pilot.sails.target_stage == 3, "W affected merchant")
	var different := 0
	for sign_helm in [-1, 1]:
		var key := KEY_A if sign_helm < 0 else KEY_D
		_key(key, true)
		for tick in 60:
			await process_frame
			if trader.rudder_controller.steer != sign_helm:
				different += 1
		print("key ", OS.get_keycode_string(key), " | rudder deg captain %.2f merchant %.2f" % [
			scene.player.rudder_controller.angle_deg, trader.rudder_controller.angle_deg])
		_check(scene.player.rudder_controller.steer == sign_helm, "Player rudder")
		_key(key, false)
	_check(different > 30, "NPC copied the keyboard")
	_tap(KEY_S)
	_check(scene.player.sail_controller.target_stage == 0 and pilot.sails.target_stage == 3, "S affected merchant")
	await _frames(200)
	_tap(KEY_X)
	await _frames(370)
	print("W S X | captain stage 1 -> 0 ", Anchor.keys()[scene.player.anchor_controller.state],
		" | merchant stage ", pilot.sails.target_stage, " ", Anchor.keys()[trader.anchor_controller.state],
		" | different helm orders ", different, "/120")
	_check(scene.player.anchor_controller.state == Anchor.HOLDING and trader.anchor_controller.state == Anchor.STOWED, "X affected merchant")


func _seconds() -> float:
	return (Engine.get_physics_frames() - start_tick) / 60.0


func _pass(mark: int, distance: float) -> void:
	marks.append(mark)
	print("%s | %s at %.2f s | %.2f m | stage %d | helm %.2f deg | speed %.2f m/s" % [
		direction, "A" if mark == 0 else "B", _seconds(), distance, pilot.sails.target_stage,
		trader.rudder_controller.angle_deg, trader.horizontal_speed_through_water_m_s()])
	_check(distance <= Pilot.ARRIVAL_M and pilot.sails.target_stage == 1 and trader.anchor_controller.state == Anchor.STOWED, "Reached under sail")
	if mark == 1:
		var tag: Control = scene.get_node("CombatHUD/Tag_" + Pilot.ID)
		_check(tag.visible, "Merchant tag missing")
		for other in ["PlayerHull", "SalvoHUD", "TargetTag"]:
			var panel: Control = scene.get_node("CombatHUD/" + other)
			_check(not tag.get_global_rect().intersects(panel.get_global_rect()), "Tag overlap " + other)
		_snapshot("p15-" + direction)


func _wreck() -> void:
	var cargo := pilot.hull.cargo.duplicate(true)
	for i in 16:
		var hit := Shot.Impact.new()
		hit.kind = Shot.Kind.HULL
		hit.shot_id = i + 1
		hit.target_id = Pilot.ID
		hit.shooter_id = Combat.PLAYER_ID
		hit.position = trader.global_position
		_check(scene.combat.apply_impact(hit), "Merchant hit")
	await _frames(340)
	_check(not is_instance_valid(trader) and salvage.wrecks.size() == 1 and salvage.wrecks.values()[0].crates == cargo, "Merchant wreck")
	_check(scene.target_hull.afloat() and scene.player_hull.afloat() and harbor.state == Harbor.State.AT_SEA, "Wrong victim")
	print("merchant sunk | own wreck | original target and captain afloat")
