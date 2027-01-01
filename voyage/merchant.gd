extends Node
## The pilot owns only the orders. Wind, water, rig and rudder drive the Brig.

const Battle := preload("res://combat/combat_test.gd")
const ID := &"merchant_brig"
const BRIG := 1
const MARKS := [Vector2(86, 48), Vector2(86, -18)]
const ARRIVAL_M := 12.0
const APPROACH_M := 30.0
signal passed(mark: int, distance_m: float)

var ship: BaseShip
var hull: Battle.HullCombat.Hull
var sails: Battle.StagedSails
var marks: Array[Vector2] = []
var target: int
var step: int
var arrived := false
var error_deg := 0.0


func setup(battle: Battle, reverse: bool) -> void:
	var origin := battle.player.global_position
	for mark in MARKS:
		marks.append(Vector2(origin.x, origin.z) + mark)
	target = 1 if reverse else 0
	step = -1 if reverse else 1
	var start := marks[target] + Vector2(8.0, 44.0 * step)
	ship = load(ShipSwitcherHUD.SHIPS[BRIG].scene).instantiate()
	ship.name = "Merchant"
	ship.get_node("ChaseCamera").free()
	var mast := Marker3D.new()
	mast.name = "TagAnchor"
	mast.position = Vector3.UP * 38.0
	ship.add_child(mast)
	ship.set_meta(&"combat_id", ID)
	ship.position = battle.to_local(Vector3(start.x, battle.player.ocean.global_position.y - 1.0, start.y))
	ship.rotation.y = deg_to_rad(15.0 if reverse else 165.0)
	ShipSwitcherHUD.configure_sailing(ship, BRIG)
	battle.add_child(ship)
	ship.use_external_helm()
	sails = ship.sail_controller
	hull = battle.combat.register(ship, Battle.HullCombat.Source.BOT, 160)
	battle.track_bot(hull, "TÜCCAR")
	var prefix := "%d/%s/" % [battle.combat.get_instance_id(), ID]
	hull.cargo[prefix + "1"] = {"kind": &"cloth", "units": 6, "space": 2}
	hull.cargo[prefix + "2"] = {"kind": &"tea", "units": 1, "space": 2}


func _physics_process(delta: float) -> void:
	if not hull.afloat():
		set_physics_process(false)
		return
	if arrived:
		if sails.target_stage > 0:
			sails.step_stage(-1)
		elif ship.anchor_controller.sails_furled() and ship.anchor_controller.toggle():
			set_physics_process(false)
		return
	var here := Vector2(ship.global_position.x, ship.global_position.z)
	var offset := marks[target] - here
	if offset.length() <= ARRIVAL_M:
		passed.emit(target, offset.length())
		if target + step < 0 or target + step >= marks.size():
			# The delivery ends in open water, clear of the quay.
			arrived = true
			sails.step_stage(-1)
			return
		target += step
		offset = marks[target] - here
	var stage := 1 if offset.length() < APPROACH_M else 3
	if sails.target_stage != stage:
		sails.step_stage(signi(stage - sails.target_stage))

	var forward := ShipAxes.forward_of(ship.global_transform)
	var bow := Vector2(forward.x, forward.z)
	var motion := Vector2(ship.linear_velocity.x, ship.linear_velocity.z)
	var drift := clampf(rad_to_deg(bow.angle_to(motion)), -24.0, 24.0)
	error_deg = rad_to_deg(bow.angle_to(offset)) - drift * smoothstep(0.3, 1.2, motion.length())
	# Positive helm turns to starboard, i.e. negative world Y angular velocity.
	var rudder := ship.rudder_controller
	var goal := clampf(2.0 * error_deg + 5.0 * rad_to_deg(ship.angular_velocity.y),
		-rudder.max_angle_deg, rudder.max_angle_deg)
	var difference := goal - rudder.angle_deg
	rudder.steer = signf(difference) if absf(difference) > 0.4 else 0.0
	rudder.advance(delta)
