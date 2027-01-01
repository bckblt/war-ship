extends "res://validation/p04/aim_scenario.gd"
## Both the loss and the water surface come from the live combat scene.

const Salvage := preload("res://combat/salvage.gd")
const Wreck := preload("res://combat/wreck.gd")
const Battle := preload("res://combat/hull_combat.gd")
var salvage: Salvage
var wreck: Wreck
var losses: Array[Battle.Loss] = []
var manifest: Dictionary


func _run() -> void:
	await _load_battle()
	await _sink_brig(24.0)
	if is_instance_valid(wreck):
		await _inventory_checks()
	await _finish("P08 | unique wreck | whole crates | one owner each")


func _load_battle() -> void:
	if DisplayServer.get_name() == "headless":
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	change_scene_to_file("res://combat/CombatTest.tscn")
	await scene_changed
	scene = current_scene
	aim = scene.get_node("BroadsideAim")
	salvage = scene.salvage
	scene.combat.sunk.connect(func(loss): losses.append(loss))
	manifest = scene.target_hull.cargo.duplicate(true)
	_check(manifest.size() == 3 and salvage.used() == 0, "Initial cargo")


func _fire_at(point: Vector3) -> void:
	var pos := aim.camera.unproject_position(point)
	_move(pos)
	_button(pos, RIGHT, true)
	_button(pos, LEFT, true)
	_button(pos, LEFT, false)
	_button(pos, RIGHT, false)


func _sink_brig(distance: float) -> void:
	scene.target.global_position = scene.player.global_position + Vector3.RIGHT * distance
	var place := scene.target.global_position
	await _frames(15)
	var point := _sea_origin() + Vector3.RIGHT * (distance + 2.0)
	_fire_at(point)
	await _frames(484)
	_fire_at(point)
	await _frames(96)
	_check(losses.size() == 1 and salvage.wrecks.size() == 1, "Missing loss or duplicate wreck")
	if losses.size() != 1 or salvage.wrecks.size() != 1:
		return
	wreck = salvage.wrecks.values()[0]
	_check(not wreck.visible and not salvage.transfer(wreck, manifest.keys()[0]), "Premature transfer")
	_check(salvage.from_loss(losses[0]) == wreck, "Loss replay created another wreck")
	await _frames(305)
	_check(not is_instance_valid(scene.target) and wreck.visible, "Wreck did not outlive target")
	_check(scene.target_hull.cargo.is_empty() and wreck.crates == manifest, "Loss ownership")
	_check(wreck.key == "%d/%s" % [losses[0].raid_id, Combat.TARGET_ID], "Wreck key")
	_check(Vector2(wreck.global_position.x - place.x, wreck.global_position.z - place.z).length() < 0.001, "Horizontal drift")
	print("losses ", losses.size(), " | wrecks ", salvage.wrecks.size(), " | key ", wreck.key)


func _inventory_checks() -> void:
	var lo := INF
	var hi := -INF
	var error := 0.0
	for i in 90:
		await process_frame
		var p := wreck.global_position
		var expected := scene.player._surface_height_at(p, scene.player.ocean.ocean_time)
		error = maxf(error, absf(p.y - expected))
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
	_check(hi - lo > 0.001 and error < 0.001, "Wreck surface sample")
	print("90 frames | surface Y %.5f .. %.5f m | max error %.6f m" % [lo, hi, error])
	var center := _screen(Vector3.ZERO)
	for i in 3:
		_button(center, MOUSE_BUTTON_WHEEL_UP, true)
		_button(center, MOUSE_BUTTON_WHEEL_UP, false)
	await _frames(70)
	var ids := manifest.keys()
	_dump("empty")
	_snapshot("p08-wreck")
	await _frames(3)
	_check(salvage.transfer(wreck, ids[0]) and salvage.used() == 3, "First crate")
	_check(not salvage.transfer(wreck, ids[0]), "Repeated ID")
	_dump("wood aboard")
	salvage.capacity = 4
	_check(not salvage.transfer(wreck, ids[1]) and salvage.used() == 3, "Partial transfer")
	_dump("one free")
	salvage.capacity = 5
	_check(salvage.transfer(wreck, ids[1]) and salvage.used() == 5, "Exact fit")
	_check(not salvage.transfer(wreck, ids[2]) and wreck.crates.has(ids[2]), "Overflow")
	scene._on_sunk(losses[0])
	_check(salvage.from_loss(losses[0]) == wreck and salvage.wrecks.size() == 1, "Replay after transfer")
	_check(losses[0].cargo == manifest, "Snapshot modified")
	_dump("full + replay")
	await _frames(3)
	_snapshot("p08-full")
	await _frames(3)


func _dump(label: String) -> void:
	var entries := PackedStringArray()
	var total := 0
	for id in manifest:
		var owners := 0
		var owner := ""
		for debris in salvage.wrecks.values():
			if debris.crates.has(id):
				owners += 1
				owner = "wreck"
				_check(debris.crates[id] == manifest[id], "Wreck contents changed")
		for hull in scene.combat.hulls.values():
			if hull.cargo.has(id):
				owners += 1
				owner = hull.ship_id
				_check(hull.cargo[id] == manifest[id], "Cargo changed")
		_check(owners == 1, "Owner count for " + id)
		var crate: Dictionary = manifest[id]
		total += crate.units * owners
		entries.append("%s %s x%d (%d) -> %s" % [id, crate.kind, crate.units, crate.space, owner])
	print(label, " | hold ", salvage.used(), "/", salvage.capacity, " | total units ", total)
	print("  ", " | ".join(entries))
	_check(total == 12, "Conservation")


func _snapshot(label: String) -> void:
	if OS.get_cmdline_user_args().has("--capture") and DisplayServer.get_name() != "headless":
		RenderingServer.frame_post_draw.connect(func():
			var path := "user://%s.jpg" % label
			_check(root.get_texture().get_image().save_jpg(path, 0.95) == OK, path)
		, CONNECT_ONE_SHOT)


func _finish(summary: String) -> void:
	unload_current_scene()
	await _frames(6)
	if failures.is_empty():
		print("PASS ", summary)
	else:
		for message in failures:
			push_error(message)
	quit(0 if failures.is_empty() else 1)
