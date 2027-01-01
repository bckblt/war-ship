extends "res://validation/p11/lighthouse.gd"
## Fixed 60 Hz. --direct uses only the dock and ship controls. The boundary cases
## set a starting pose, then let the real hull, ocean and sails drive each leg.

const Strait := Harbor.Strait
var lane: Strait
var storm := false


func _run() -> void:
	await _begin()
	lane = harbor.strait
	storm = OS.get_cmdline_user_args().has("--storm")
	var weather := scene.player.ocean.weather
	weather.set_preset(WeatherManager.Preset.STORM if storm else WeatherManager.Preset.NORMAL, true)
	weather.set_wind_from_bearing(65 if storm else 90)
	await _frames(10)
	var wind := weather.get_wind_velocity(Vector2(scene.player.global_position.x, scene.player.global_position.z))
	print("wind from ", 65 if storm else 90, " deg | ", wind, " | %.2f m/s" % wind.length())
	_check(is_equal_approx(wind.length(), 24.0 if storm else 10.0), "Wind speed")
	var center := _screen(Vector3.ZERO)
	for i in 3:
		_button(center, MOUSE_BUTTON_WHEEL_DOWN, true)
		_button(center, MOUSE_BUTTON_WHEEL_DOWN, false)
	if OS.get_cmdline_user_args().has("--direct"):
		await _sail_from_dock()
	else:
		await _boundary_checks()
	if failures.is_empty():
		await _complete_leg()
	await _finish("P12 | 20 s outward | one open_sea request | warehouse unchanged")


func _log(label: String) -> void:
	print("%s | along %.2f m | cross %.2f m | outward %.2f m/s | error %.1f deg | %.3f s | requests %d" %
			[label, lane.along, lane.cross_track, lane.speed, lane.course_error, lane.elapsed, requests.size()])


func _sail_from_dock() -> void:
	var rudder := scene.player.rudder_controller
	var start := Engine.get_physics_frames()
	_tap(KEY_W)
	_key(KEY_A, true)
	await _frames(120)
	_key(KEY_A, false)
	for tick in 3000:
		var f := ShipAxes.forward_of(scene.player.global_transform)
		if rad_to_deg(atan2(-f.x, -f.z)) >= 87.0:
			break
		await process_frame
	_key(KEY_D, true)
	for tick in 135:
		if rudder.angle_deg >= -0.05:
			break
		await process_frame
	_key(KEY_D, false)
	print("helm centered | %.2f deg | %.2f s" % [rudder.angle_deg, (Engine.get_physics_frames() - start) / 60.0])
	for tick in 2100:
		if lane.inside:
			break
		await process_frame
	_snapshot("p12-gate")
	_log("sailed in")
	_check(lane.inside and lane.elapsed > 0.0, "Did not reach strait")
	print("W to entrance %.2f s" % ((Engine.get_physics_frames() - start) / 60.0))


func _pose(along: float, cross_track: float, velocity: float) -> void:
	var ship := scene.player
	var point := lane.global_position + Vector3(-along, -1.0, cross_track)
	ship.global_transform = Transform3D(Basis(Vector3.UP, PI / 2 if velocity < 0 else -PI / 2), point)
	ship.linear_velocity = Vector3.LEFT * velocity
	ship.angular_velocity = Vector3.ZERO


func _boundary_checks() -> void:
	var ship := scene.player
	# Disconnect the anchor from the ship for this fixture, before any qualifying tick.
	ship.anchor_controller.set_physics_process(false)
	ship.anchor_controller = null
	scene.get_node("NavigationHUD").set_ship(ship)
	_check(not scene.issue_order(Combat.PLAYER_ID, Combat.Order.ANCHOR), "No anchor order")
	ship.freeze = true
	_pose(110, 0, 0)
	await _frames(30)
	_log("stationary, no anchor")
	_check(lane.inside and lane.elapsed == 0.0, "Stationary progress")
	ship.freeze = false
	_pose(110, 0, -5.0)
	await _frames(90)
	_log("reverse")
	_check(lane.inside and lane.speed < 0 and lane.elapsed == 0.0, "Reverse progress")
	_snapshot("p12-reverse")
	await _frames(4)
	_pose(1, 0, 8.23)
	for i in 4:
		_tap(KEY_W)
	await _frames(1140)
	_log("19 s")
	_check(is_equal_approx(lane.elapsed, 19.0) and requests.is_empty(), "19 s")
	if not failures.is_empty():
		return
	# Put the hull just inside the side line and let lateral momentum carry it across.
	_pose(lane.along, Strait.HALF_WIDTH - 0.1, 0.0)
	ship.linear_velocity = Vector3.BACK * 4.0
	await _frames(1)
	_check(lane.inside and is_equal_approx(lane.elapsed, 19.0), "Sideways motion")
	await _frames(5)
	_log("outside")
	_check(not lane.inside and lane.elapsed == 0.0 and lane.reset_notice > 0 and requests.is_empty(), "Boundary reset")
	_pose(1, 0, 8.23)
	await _frames(1)
	_log("re-enter")
	_check(is_equal_approx(lane.elapsed, 1.0 / 60.0), "Re-entry must start from zero")


func _complete_leg() -> void:
	var begin := lane.along
	_check(lane.inside and is_equal_approx(lane.elapsed, 1.0 / 60.0), "First tick")
	await _frames(599)
	_log("midway")
	_snapshot("p12-progress")
	await _frames(599)
	_log("last incomplete")
	_check(lane.inside and is_equal_approx(lane.elapsed, 1199.0 / 60.0) and requests.is_empty(), "Early completion")
	await _frames(1)
	_log("finish")
	print("distance from first sample %.2f m | room %.2f m" % [lane.along - begin, Strait.LENGTH - lane.along])
	_check(lane.inside and lane.requested and harbor.exit_route == Strait.ROUTE, "No success")
	_check(requests == [[plan.raid_id, Combat.PLAYER_ID, Strait.ROUTE]], "Request count or ID")
	_snapshot("p12-exit")
	await _frames(90)
	port.exit_requested.emit(plan.raid_id, Combat.PLAYER_ID, Port.ROUTE)
	_check(requests.size() == 1 and plan.stock == baseline and scene.player_hull.cargo == onboard, "Duplicate or settlement")
