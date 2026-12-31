extends "res://validation/p01/corvette_launch.gd"
## P02. Use the same main scene, F-key selection and W input as the P01 launch.

const SCHOONER := "res://ship/configs/tier1_schooner.tres"
const SECOND_W := 15 * HZ
const FULL := 18 * HZ
const COMMANDS := {SECOND_W: KEY_W, 20 * HZ: KEY_S, 21 * HZ: KEY_W, 22 * HZ: KEY_S, 23 * HZ: KEY_S}
const F1_SPEED := {10 * HZ: 4.95116, 15 * HZ: 5.97319}
const F3_SPEED := {10 * HZ: 5.0, 15 * HZ: 6.0}
var errors: Array[String] = []
var reference := {}
var baseline := false


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	baseline = args.has("--baseline")
	if Engine.physics_ticks_per_second != HZ or Engine.time_scale != 1.0:
		push_error("P02 requires 60 Hz and normal simulation time.")
		quit(1)
		return
	for scenario in ["F1", "F1_return", "F3_hold", "F3_step"]:
		await physics_frame
		var scene := MAIN.instantiate()
		var ocean := scene.get_node("Ocean") as OceanWater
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
		if scenario != "F1":
			_press(KEY_F3)
			if scene.get_node("ShipBody").physics_config.resource_path != PROFILE:
				errors.append("F3 profile mismatch")
		if scenario == "F1_return":
			_press(KEY_F1)
		await _measure(scenario, scene.get_node("ShipBody"), weather)
		scene.free()
	if not errors.is_empty():
		for message in errors:
			push_error(message)
		quit(1)
		return
	var path := args[0] if not args.is_empty() and args[0] != "--baseline" else "user://p02.csv"
	var csv := FileAccess.open(path, FileAccess.WRITE)
	if csv == null:
		push_error("Cannot write P02 CSV")
		quit(1)
		return
	csv.store_csv_line(["scenario", "tick", "seconds", "target_stage", "wind_ms",
			"area_m2", "forward_force_n", "forward_kn", "starboard_kn"])
	for row in rows:
		csv.store_csv_line(row)
	csv.close()
	print("P02 OK | ", path)
	quit()


func _measure(scenario: String, ship: BaseShip, weather: WeatherManager) -> void:
	var f1 := scenario.begins_with("F1")
	var step := scenario == "F3_step"
	var sails = ship.sail_controller
	var air := ship.get_node("ApparentWind") as SailApparentWind
	var profile := ship.physics_config
	if profile.resource_path != (SCHOONER if f1 else PROFILE) or \
			profile.low_speed_sail_force_multiplier != (1.0 if f1 else 1.5):
		errors.append(scenario + ": wrong profile or low speed multiplier")
		return
	var area_one := 0.0
	var area_two := 0.0
	for sail in sails.rig.sails:
		if sails.stages[0].has(sail.id):
			area_one += sail.area
		if sails.stages[1].has(sail.id):
			area_two += sail.area
	if area_one <= 0.0 or area_two <= 0.0:
		errors.append(scenario + ": missing sail group")
		return
	_press(KEY_W)
	var previous_kn := 0.0
	var max_delta_kn := 0.0
	var goals := F1_SPEED if f1 else F3_SPEED
	var last_tick := SECOND_W if f1 else (26 if step else 21) * HZ
	var start := Engine.get_physics_frames()
	for tick in range(last_tick + 1):
		if tick > 0:
			await physics_frame
		if Engine.get_physics_frames() - start != tick or ship.anchor_controller.sails_locked() \
				or ship.rudder_controller.angle_deg != 0.0 or ship.ocean.current.speed != 0.0:
			errors.append("%s: simulation conditions changed at tick %d" % [scenario, tick])
			return
		var velocity := ship.horizontal_velocity_through_water_m_s()
		var bow := (ship.global_basis * ShipAxes.FORWARD).slide(Vector3.UP).normalized()
		var right := (ship.global_basis * ShipAxes.STARBOARD).slide(Vector3.UP).normalized()
		var speed := Vector2(velocity.dot(bow), velocity.dot(right)) * KNOTS
		var drive := ship.last_sail_force.dot(bow)
		var area := 0.0
		for i in sails.rig.sails.size():
			area += sails.deployment[i] * sails.rig.sails[i].area
		var calm := scenario == "F3_hold" and tick > 20 * HZ
		var wind := air.true_wind_velocity_m_s if tick > 0 else WIND
		if not speed.is_finite() or not is_finite(drive) or not wind.is_equal_approx(Vector3.ZERO if calm else WIND):
			errors.append("%s: invalid sample at tick %d" % [scenario, tick])
			return
		if scenario == "F1" or scenario == "F3_hold":
			reference[tick] = speed
		elif tick <= SECOND_W and speed.distance_to(reference[tick]) > 0.0001:
			errors.append("%s: launch changed at tick %d" % [scenario, tick])
			return
		if goals.has(tick):
			var goal: float = goals[tick]
			if (f1 or not baseline) and absf(speed.x - goal) > 0.01:
				errors.append("%s: %.4f kn at tick %d, expected %.4f" % [scenario, speed.x, tick, goal])
		if step and tick > SECOND_W and tick <= 20 * HZ:
			var expected := area_one + area_two * smoothstep(SECOND_W, FULL, tick)
			max_delta_kn = maxf(max_delta_kn, absf(speed.x - previous_kn))
			if absf(area - expected) > 0.01 or max_delta_kn > 0.02:
				errors.append("Discontinuous deployment or speed at tick %d" % tick)
				return
			if tick == 20 * HZ:
				print("Max step %.6f kn | gain vs hold %.6f kn" % [max_delta_kn, speed.x - reference[tick].x])
				if speed.x <= reference[tick].x:
					errors.append("No stage-two speed gain")
		if calm and drive > 0.01:
			errors.append("Positive forward drive in calm air")
			return
		if step and tick == last_tick and (sails.target_stage != 0 or area > 0.01 or ship.last_sail_force.length() > 0.01):
			errors.append("Sails or force remain after furling")
		if tick % HZ == 0 or (step and (abs(tick - SECOND_W) <= 1 or abs(tick - FULL) <= 1 or tick == 990)) \
				or (calm and tick == 20 * HZ + 1):
			rows.append(PackedStringArray([scenario, tick, "%.6f" % (float(tick) / HZ), sails.target_stage,
					"%.4f" % wind.length(), "%.6f" % area, "%.4f" % drive, "%.6f" % speed.x, "%.6f" % speed.y]))
		previous_kn = speed.x
		# Inputs are applied after recording the sample at the specified time.
		if step and COMMANDS.has(tick):
			var command: Key = COMMANDS[tick]
			var stage_before: int = sails.target_stage
			var deployment_before: PackedFloat32Array = sails.deployment.duplicate()
			_press(command)
			if sails.target_stage != stage_before + (1 if command == KEY_W else -1) \
					or sails.deployment != deployment_before \
					or not velocity.is_equal_approx(ship.horizontal_velocity_through_water_m_s()):
				errors.append("Incorrect or discontinuous sail command at tick %d" % tick)
		if scenario == "F3_hold" and tick == 20 * HZ:
			weather.set_target(0.0, 180.0, 2.0, true)
