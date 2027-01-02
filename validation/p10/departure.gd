extends "res://validation/p08/cargo.gd"

const Harbor := preload("res://voyage/harbor.gd")
const Manifest := Harbor.Manifest
var harbor: Harbor
var plan: Manifest
var initial: Dictionary


func _run() -> void:
	await _open_dock()
	_press_button("salt_more")
	_press_button("tea_more")
	_check(plan.used() == 4 and plan.stock == initial, "Edit touched stock")
	_press_button("Cancel")
	_check(plan.draft == Manifest.EMPTY and plan.stock == initial, "Cancel")
	_state("cancel")
	_press_button("tea_more", 3)
	_press_button("Launch")
	harbor.launch()
	await _frames(2)
	_check(plan.used() == 6 and harbor.battle == null and plan.raid_id == 0 and plan.stock == initial, "Overload")
	_state("overload")
	_snapshot("p10-overload")
	await _frames(3)
	_press_button("Cancel")
	plan.mode = Manifest.Mode.PVPVE
	harbor.launch()
	_check(not harbor.launching and plan.stock == initial, "Locked mode")
	plan.mode = Manifest.Mode.PVE
	plan.draft.iron = 108
	harbor.launch()
	_check(not harbor.launching and plan.stock == initial, "Invalid quantity")
	_press_button("Cancel")
	_press_button("iron_more", 3)
	_press_button("salt_more")
	_press_button("tea_more")
	var prepared := plan.draft.duplicate()
	var normal := harbor.encounter
	harbor.encounter = null
	_press_button("Launch")
	await _frames(3)
	_check(harbor.battle == null and plan.stock == initial and plan.draft == prepared and not harbor.launching, "Failed open")
	_state("load failure")
	harbor.encounter = normal
	_press_button("tea_less")
	_press_button("tea_more")
	_snapshot("p10-dock")
	await _frames(3)
	await _embark()
	if is_instance_valid(scene):
		await _check_cargo()
	await _finish("P10 | cancel, overload, locked mode, invalid stock, failed open, double click, one raid")


func _open_dock() -> void:
	if DisplayServer.get_name() == "headless":
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	change_scene_to_file("res://voyage/Harbor.tscn")
	await scene_changed
	harbor = current_scene
	plan = harbor.manifest
	initial = plan.stock.duplicate()
	await _frames(6)
	_state("initial")


func _press_button(id: String, count := 1) -> void:
	var button: Button = harbor.dock.get_node(id)
	var p := button.get_global_rect().get_center()
	_move(p)
	for i in count:
		_button(p, LEFT, true)
		_button(p, LEFT, false)


func _state(label: String) -> void:
	print(label, " | stock ", plan.stock, " | draft ", plan.draft, " | raid ", plan.raid_id)


func _embark() -> void:
	_press_button("Launch", 2)
	await _frames(10)
	scene = harbor.battle
	_check(is_instance_valid(scene) and plan.raid_id != 0, "No encounter")
	if not is_instance_valid(scene):
		return
	aim = scene.get_node("BroadsideAim")
	salvage = scene.salvage
	_check(plan.raid_id == scene.combat.get_instance_id() and plan.mode == Manifest.Mode.PVE, "Raid identity")
	_check(aim.state == State.INACTIVE and not is_instance_valid(harbor.dock), "Menu input leaked")


func _check_cargo() -> void:
	var current := plan.stock.duplicate()
	harbor.launch()
	_check(not plan.embark(scene), "Duplicate commit")
	await _frames(3)
	var raids := 0
	for child in harbor.get_children():
		if child is Combat:
			raids += 1
	var cannon := scene.get_node("Cannon")
	_state("double click")
	print("encounters ", raids, " | rounds ", cannon.ammunition, " | hold ", salvage.used(), "/", salvage.capacity, " | ", scene.player_hull.cargo)
	_check(raids == 1 and plan.draft == Manifest.EMPTY and current == plan.stock, "Repeat launch")
	_check(plan.stock == {&"iron": 60, &"chain": 36, &"fire": 24, &"salt": 7, &"tea": 3, &"wood": 4, &"cloth": 4, &"rope": 4}, "Warehouse mismatch")
	_check(cannon.ammunition == 36 and salvage.used() == 3 and scene.player_hull.cargo.size() == 2, "Wrong ship inventory")
	var totals := plan.stock.duplicate()
	totals.iron += cannon.ammunition
	totals.chain += cannon.chain_ammunition
	totals.fire += cannon.fire_ammunition
	for crate in scene.player_hull.cargo.values():
		totals[crate.kind] += crate.units
	_check(totals == initial, "Conservation")
	_snapshot("p10-sea")
	await _frames(3)
	_fire_at(_sea_origin() + Vector3.RIGHT * 44.0)
	await _frames(10)
	print("after firing | rounds ", cannon.ammunition, " | stock ", plan.stock)
	_check(cannon.ammunition == 24 and current == plan.stock, "Ammo not isolated")
