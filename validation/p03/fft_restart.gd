extends SceneTree
## GPU regression. Repeated starts at 60 Hz must produce the same first FFT sample.
const TRIALS := 14
const SCENE := "res://combat/CombatTest.tscn"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("FFT restart test requires a rendering device.")
		quit(1)
		return
	var reference := 0.0
	var passed := true
	for trial in TRIALS:
		if trial == 0:
			change_scene_to_file(SCENE)
		else:
			reload_current_scene()
		await scene_changed
		var ship := current_scene.get_node("ShipBody") as BaseShip
		var ocean := current_scene.get_node("Ocean") as OceanWater
		var spawn := Vector2(ship.global_position.x, ship.global_position.z)
		var sampled := false
		for tick in 24:
			await physics_frame
			if not ship.global_transform.is_finite() or not ship.linear_velocity.is_finite():
				push_error("Invalid hull state on load %d tick %d" % [trial + 1, tick])
				passed = false
				break
			if sampled or not WaterHeight.fft_has_snapshot():
				continue
			sampled = true
			var height := WaterHeight.get_height(spawn, ocean.ocean_time)
			print("Load %02d | first FFT height %+.6f m" % [trial + 1, height])
			if trial == 0:
				reference = height
			if not is_finite(height) or absf(height - reference) > 0.001:
				push_error("First FFT sample changed across loads")
				passed = false
		if not sampled:
			push_error("Missing FFT readback on load %d" % (trial + 1))
			passed = false
		if not passed:
			break
	unload_current_scene()
	for frame in 5:
		await process_frame
	if passed:
		print("PASS P03 FFT")
	quit(0 if passed else 1)
