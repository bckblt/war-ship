extends "res://validation/p08/cargo.gd"
## Real viewport input at 60 Hz. The additional wreck is a fixture for contested transfers.

const Anchor := AnchorController.State
const Looting := preload("res://combat/looting.gd")
const Block := Looting.Block
var loot: Looting
var anchor: AnchorController


func _run() -> void:
	await _load_battle()
	loot = scene.looting
	anchor = scene.player.anchor_controller
	await _sink_brig(18.0)
	if OS.get_cmdline_user_args().has("--drift"):
		if is_instance_valid(wreck):
			await _drop_anchor(245)
			_tap(KEY_F)
			_check(loot.active, "Start just inside the radius")
			await _frames(180)
			_check(anchor.state == Anchor.HOLDING and not loot.active and wreck.crates == manifest, "Drift abort")
			_reject(Block.DISTANCE)
			_dump("outside radius")
		await _finish("P09 | drift past 26 m | no cargo transferred")
		return
	if is_instance_valid(wreck):
		await _drop_anchor(60)
		if failures.is_empty():
			await _interruptions()
			await _collect_and_leave()
	await _finish("P09 | HOLDING only | one timed crate | port fired | X canceled second")


func _tap(code: Key) -> void:
	_key(code, true)
	_key(code, false)


func _reject(reason: Block) -> void:
	_tap(KEY_F)
	print("F | ", Anchor.keys()[anchor.state], " | %.2f m | " % loot.distance_to(wreck), Block.keys()[loot.blocker()], " | active ", loot.active)
	_check(not loot.active and loot.blocker() == reason and salvage.used() == 0, "Expected block: " + Block.keys()[reason])


func _drop_anchor(sail_ticks: int) -> void:
	_check(loot.focus == wreck and loot.selected_id == manifest.keys()[0], "Wreck selection")
	_tap(KEY_W)
	await _frames(sail_ticks)
	var deployed: float = Array(scene.player.sail_controller.deployment).max()
	print("sail | %.1f%%" % (100 * deployed))
	_check(deployed > 0.001, "No sail deployed")
	_reject(Block.SAILS)
	_tap(KEY_S)
	await _frames(241)
	_check(anchor.sails_furled(), "Sails not furled")
	_reject(Block.ANCHOR)
	_tap(KEY_X)
	await _frames(12)
	_check(anchor.state == Anchor.RELEASING, "Release")
	_reject(Block.DROPPING)
	await _frames(210)
	_check(anchor.state == Anchor.DESCENDING, "Descent")
	_reject(Block.DROPPING)
	_snapshot("p09-descent")
	await _frames(155)
	_check(anchor.state == Anchor.HOLDING and not loot.active and loot.blocker() == Block.NONE, "No automatic start on bite")
	print("HOLDING | %.2f m | pending F " % loot.distance_to(wreck), loot.active)


func _interruptions() -> void:
	_tap(KEY_F)
	await _frames(4)
	_check(loot.active, "Sail setup")
	# A forced rig change tests the guard even though W is normally locked by the anchor.
	scene.player.sail_controller.deployment[0] = 0.5
	await _frames(1)
	_reject(Block.SAILS)
	scene.player.sail_controller.deployment[0] = 0.0

	var other := Wreck.new()
	other.key = "fixture"
	other.crates = {"other": {"kind": &"rope", "units": 2, "space": 2}}
	salvage.add_child(other)
	other.setup(_sea_origin() + Vector3.LEFT * 10.0, salvage._height)
	salvage.wrecks[other.key] = other
	_tap(KEY_F)
	await _frames(10)
	other.show()
	await _frames(169)
	_check(loot.distance_to(other) < loot.distance_to(wreck), "Fixture must be closer")
	_check(loot.active and loot.focus == wreck and loot.selected_id == manifest.keys()[0], "Selection changed")
	salvage.capacity = 2
	await _frames(1)
	_check(not loot.active and salvage.used() == 0 and wreck.crates == manifest, "Last tick capacity")
	_check(loot.focus == other and loot.selected_id == "other", "Next available wreck")
	salvage.capacity = 5
	_tap(KEY_F)
	await _frames(179)
	_check(loot.active and loot.focus == other and salvage.used() == 0, "Contested crate")
	other.crates.erase("other")
	await _frames(1)
	_check(not loot.active and salvage.used() == 0 and loot.focus == wreck, "Last tick ownership")
	salvage.wrecks.erase(other.key)
	other.queue_free()
	print("nearer wreck | locked 179 ticks | capacity and ownership rejected at tick 180")
	_dump("before loading")
	_tap(KEY_E)
	_check(loot.selected_id == manifest.keys()[1], "E selection")
	_tap(KEY_Q)
	_check(loot.selected_id == manifest.keys()[0], "Q selection")
	_snapshot("p09-ready")
	await _frames(3)


func _collect_and_leave() -> void:
	var cannon := scene.get_node("Cannon")
	var wood: String = manifest.keys()[0]
	var cloth: String = manifest.keys()[1]
	var start := _sea_origin()
	_tap(KEY_F)
	await _frames(80)
	_check(loot.active and loot.selected_id == wood, "First F")
	_tap(KEY_E)
	_tap(KEY_F)
	_check(loot.selected_id == wood and loot.elapsed > 1.3, "Repeated input changed active transfer")
	_fire_at(_sea_origin() + Vector3.LEFT * 32.0)
	_check(cannon.ammunition == 36 and not cannon.port.is_ready() and loot.active, "Port salvo while loading")
	print("HOLDING | %.2f s | port salvo | remaining rounds " % loot.elapsed, cannon.ammunition)
	_snapshot("p09-loading")
	await _frames(99)
	_check(loot.active and salvage.used() == 0 and wreck.crates == manifest, "First crate arrived early")
	await _frames(1)
	_check(not loot.active and salvage.used() == 3 and scene.player_hull.cargo.has(wood), "First crate at 3 s")
	_check(anchor.state == Anchor.HOLDING and not scene.player.freeze, "Ship frozen or unmoored")
	print("180 ticks | %.3f m horizontal motion | %.2f m range" % [start.distance_to(_sea_origin()), loot.distance_to(wreck)])
	_dump("first complete")
	_tap(KEY_F)
	await _frames(90)
	_check(loot.active and loot.selected_id == cloth and is_equal_approx(loot.elapsed, 1.5), "Second halfway")
	_tap(KEY_X)
	_check(not loot.active and loot.elapsed == 0 and anchor.state == Anchor.RETRIEVING, "X must cancel immediately")
	print("X | 1.50 s of second crate | ", Anchor.keys()[anchor.state], " | active ", loot.active)
	await _frames(4)
	_snapshot("p09-cancel")
	await _frames(605)
	_check(anchor.state == Anchor.STOWED and not loot.active, "Retrieval complete")
	_check(scene.player_hull.cargo.keys() == [wood] and wreck.crates.size() == 2 and wreck.crates.has(cloth), "Departure inventory")
	_dump("stowed")
