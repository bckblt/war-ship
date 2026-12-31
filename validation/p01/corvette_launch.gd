extends SceneTree
## P01. Run as a standalone --script, with an optional output CSV path after --.

const MAIN := preload("res://main.tscn")
const HULL := "res://ship/tiers/Tier3Corvette.tscn"
const PROFILE := "res://ship/configs/tier3_corvette.tres"
const STAGE_ONE := ["sail_main_2", "sail_fore_2", "sail_mizzen_1"]
const KNOTS := 3600.0 / 1852.0
const TARGETS := {10: 5.0, 15: 6.0}
const WIND := Vector3(-10.0, 0.0, 0.0)
const HZ := 60
var rows: Array[PackedStringArray] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if Engine.physics_ticks_per_second != HZ or Engine.time_scale != 1.0:
		push_error("P01 requires 60 Hz and normal simulation time.")
		quit(1)
		return
	for trial in range(1, 4):
		await physics_frame
		var scene := MAIN.instantiate()
		var ocean := scene.get_node("Ocean") as OceanWater
		# Select the CPU sea before _ready, without changing the saved scene.
		ocean.wave_mode = OceanWater.WaveMode.GERSTNER
		var weather := WeatherManager.new()
		weather.automatic_weather_enabled = false
		weather.procedural_wind_enabled = false
		weather.gusts_enabled = false
		weather.regional_wind_enabled = false
		ocean.add_child(weather)
		ocean.weather = weather
		root.add_child(scene)
		weather.set_preset(WeatherManager.Preset.NORMAL, true)
		weather.set_wind_from_bearing(90.0)
		ocean.current.speed = 0.0
		_press(KEY_F3)
		var ship := scene.get_node("ShipBody") as BaseShip
		var error := await _launch(trial, ship, ocean)
		scene.free()
		if not error.is_empty():
			push_error("P01 run %d: %s" % [trial, error])
			quit(1)
			return

	var args := OS.get_cmdline_user_args()
	var path := args[0] if not args.is_empty() else "user://p01.csv"
	var csv := FileAccess.open(path, FileAccess.WRITE)
	if csv == null:
		push_error("Cannot write P01 CSV: %s" % FileAccess.get_open_error())
		quit(1)
		return
	csv.store_csv_line(["run", "tick", "seconds", "physics_hz", "waves", "stage",
			"deployment", "wind_x_ms", "wind_z_ms", "current_ms", "heading_deg",
			"velocity_x_ms", "velocity_z_ms", "bow_x", "bow_z", "starboard_x",
			"starboard_z", "forward_kn", "starboard_kn",
			"target_kn", "forward_minus_target_kn"])
	for row in rows:
		csv.store_csv_line(row)
	csv.close()
	print("P01 OK | %d rows | %s" % [rows.size(), path])
	quit()


func _press(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		root.push_input(event)


func _launch(trial: int, ship: BaseShip, ocean: OceanWater) -> String:
	if ship.scene_file_path != HULL or ship.physics_config.resource_path != PROFILE:
		return "F3 did not select the Corvette hull and profile."
	var sails = ship.sail_controller
	var air := ship.get_node("ApparentWind") as SailApparentWind
	if ship.ocean != ocean or ship.ocean_provider != null or WaterHeight.fft_enabled \
			or ocean.wave_mode != OceanWater.WaveMode.GERSTNER or ocean.ocean_time != 0.0:
		return "Unexpected water provider."
	if not ship.linear_velocity.is_zero_approx() or not ship.angular_velocity.is_zero_approx():
		return "Ship is moving at launch."
	if not ShipAxes.forward_of(ship.global_transform).is_equal_approx(Vector3.FORWARD):
		return "Ship is not pointing north."
	if sails.target_stage != 0 or sails.duration != 3.0 or Array(sails.stages[0]) != STAGE_ONE:
		return "Unexpected sail group, duration or initial stage."
	var rig_ids := []
	for sail in sails.rig.sails:
		rig_ids.append(String(sail.id))
	for id in STAGE_ONE:
		if rig_ids.count(id) != 1:
			return "Expected one sail named %s." % id
	print("F3 | %s | %s | %s" % [ship.scene_file_path, ship.physics_config.resource_path, ship.global_position])
	var start := Engine.get_physics_frames()
	var previous_sea_time := 0.0
	_press(KEY_W)
	# physics_frame precedes the next physics update. Tick 0 is the W edge.
	for tick in range(15 * HZ + 1):
		if tick > 0:
			await physics_frame
		if Engine.get_physics_frames() - start != tick:
			return "Skipped physics frame at tick %d." % tick
		# Buoyancy can sample the next sea step before physics_frame. Use elapsed
		# physics ticks for the launch, and check sea cadence after the first update.
		if tick > 1 and not is_equal_approx(ocean.ocean_time - previous_sea_time, 1.0 / HZ):
			return "Unexpected sea cadence at tick %d." % tick
		previous_sea_time = ocean.ocean_time
		var xz := Vector2(ship.global_position.x, ship.global_position.z)
		var wind := ocean.weather.get_wind_velocity(xz)
		var current := ocean.current.get_velocity(xz)
		if not Vector3(wind.x, 0, wind.y).is_equal_approx(WIND) or not current.is_zero_approx():
			return "Wind or current changed at tick %d." % tick
		if tick > 0 and not air.true_wind_velocity_m_s.is_equal_approx(WIND):
			return "Sails received unexpected wind at tick %d." % tick
		if ship.anchor_controller.sails_locked() or sails.target_stage != 1 or ship.rudder_controller.angle_deg != 0.0:
			return "Anchor, helm or sail command changed at tick %d." % tick
		var expected := smoothstep(0.0, 3.0, float(tick) / HZ)
		var fraction := 0.0
		for i in sails.rig.sails.size():
			var deployed: float = sails.deployment[i]
			var in_group := STAGE_ONE.has(rig_ids[i])
			if absf(deployed - (expected if in_group else 0.0)) > 0.0001:
				return "Unexpected sail deployment at tick %d." % tick
			fraction = maxf(fraction, deployed)
		if tick % HZ != 0:
			continue
		var seconds := int(tick / float(HZ))
		var velocity := ship.horizontal_velocity_through_water_m_s()
		var bow := (ship.global_basis * ShipAxes.FORWARD).slide(Vector3.UP).normalized()
		var right := (ship.global_basis * ShipAxes.STARBOARD).slide(Vector3.UP).normalized()
		if not velocity.is_finite() or bow.is_zero_approx() or right.is_zero_approx():
			return "Invalid velocity or axes."
		var forward := velocity.dot(bow) * KNOTS
		var lateral := velocity.dot(right) * KNOTS
		var target := ""
		var difference := ""
		if TARGETS.has(seconds):
			target = "%.2f" % TARGETS[seconds]
			difference = "%.6f" % (forward - TARGETS[seconds])
			print("Run %d | %ds | forward %.6f kn | starboard %.6f kn | delta %s kn" % [
					trial, seconds, forward, lateral, difference])
		rows.append(PackedStringArray([trial, tick, seconds, HZ, "Gerstner", sails.target_stage,
				"%.6f" % fraction, "%.6f" % wind.x, "%.6f" % wind.y, "%.6f" % current.length(),
				"%.6f" % NavigationHUD.heading_of(ship.global_transform), "%.9f" % velocity.x,
				"%.9f" % velocity.z, "%.9f" % bow.x, "%.9f" % bow.z, "%.9f" % right.x,
				"%.9f" % right.z, "%.6f" % forward, "%.6f" % lateral, target, difference]))
	return ""
