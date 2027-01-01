extends "res://validation/p12/strait.gd"

var anchor: AnchorController
var checkpoint: Transform3D
var velocity: Vector3
var spin: Vector3


func _run() -> void:
	await _begin()
	lane = harbor.strait
	anchor = scene.player.anchor_controller
	await _place(port.bay.global_position)
	_tap(KEY_X)
	await _wait_lit()
	_key(KEY_C, true)
	await _frames(60)
	_key(KEY_C, false)
	_check(anchor.state == Anchor.HOLDING and anchor.sails_locked() and not harbor.chain_cut.holding, "Release")
	_check(port.elapsed > 1.0 and plan.anchor_owned, "Early release affected active anchor")
	_tap(KEY_X)
	_tap(KEY_W)
	await _frames(120)
	print("released at 1 s | X then W | ", Anchor.keys()[anchor.state], " | stage ", scene.player.sail_controller.target_stage)
	_check(anchor.state == Anchor.RETRIEVING and scene.player.sail_controller.target_stage == 0, "Normal lock")
	await _frames(490)
	_check(anchor.state == Anchor.STOWED and plan.anchor_owned, "Normal retrieval")
	manifest = scene.target_hull.cargo.duplicate(true)
	scene.combat.sunk.connect(func(loss): losses.append(loss))
	await _sink_brig(18.0)
	if is_instance_valid(wreck):
		await _cut_during_looting()
	if failures.is_empty():
		await _escape()
	await _finish("P13 | 2 s cut | no impulse | one crate retained | open sea only")


func _cut_during_looting() -> void:
	_tap(KEY_X)
	await _wait_lit()
	# The launch salt occupies one slot. Take cloth, then start the rope.
	_tap(KEY_E)
	_tap(KEY_F)
	await _frames(181)
	var cloth: String = manifest.keys()[1]
	_check(scene.player_hull.cargo.has(cloth) and salvage.used() == 3, "First loot")
	_tap(KEY_F)
	_check(scene.looting.active and scene.looting.selected_id == manifest.keys()[2], "Second loot")
	_key(KEY_C, true)
	await _frames(80)
	_check(harbor.chain_cut.holding and port.elapsed > 4.0, "Missing warning")
	_snapshot("p13-warning")
	await _frames(39)
	_check(anchor.state == Anchor.HOLDING and scene.looting.active, "Cut before 120 ticks")
	anchor.state_changed.connect(_at_cut, CONNECT_ONE_SHOT)
	# Sample immediately before the cut, after the physics server synced the ship.
	physics_frame.connect(_before_cut, CONNECT_ONE_SHOT)
	await _frames(1)
	_key(KEY_C, false)
	_check(anchor.state == Anchor.LOST and not anchor.sails_locked() and not plan.anchor_owned, "Lost")
	_check(not scene.looting.active and scene.player_hull.cargo.has(cloth) and wreck.crates.has(manifest.keys()[2]), "Interrupted loot")
	_dark("cut after 2 s")
	_tap(KEY_X)
	_tap(KEY_F)
	_check(not plan.repair_anchor() and not scene.looting.active and anchor.state == Anchor.LOST, "X/F/repair at sea")
	_check(scene.looting.blocker() == scene.looting.Block.LOST, "Wrong loot hint")
	_tap(KEY_W)
	await _frames(6)
	_check(scene.player.sail_controller.target_stage == 1 and anchor.last_force == Vector3.ZERO, "W or residual force")
	print("cut then W | stage 1 | hold ", salvage.used(), " | cloth aboard | rope on wreck | X/F rejected")
	_snapshot("p13-lost")
	await _frames(4)


func _before_cut() -> void:
	checkpoint = scene.player.global_transform
	velocity = scene.player.linear_velocity
	spin = scene.player.angular_velocity


func _at_cut(state: int) -> void:
	_check(state == Anchor.LOST and anchor.last_force == Vector3.ZERO and anchor.hold_weight == 0 and anchor.tension == 0, "Chain restraint")
	_check(checkpoint == scene.player.global_transform and velocity == scene.player.linear_velocity and spin == scene.player.angular_velocity, "Cut impulse")
	print("cut | translation %.6f m | speed change %.6f m/s | force " % [
		checkpoint.origin.distance_to(scene.player.global_position), velocity.distance_to(scene.player.linear_velocity)], anchor.last_force)


func _escape() -> void:
	_pose(1.0, 0.0, 4.0)
	await _frames(1)
	await _frames(1198)
	_check(requests.is_empty(), "Early extraction")
	await _frames(1)
	_check(requests == [[plan.raid_id, Combat.PLAYER_ID, Strait.ROUTE]], "No open sea request")
	_check(not plan.anchor_owned and anchor.state == Anchor.LOST, "Free replacement")
	print("20 s | requests ", requests.size(), " | anchor owned ", plan.anchor_owned)
