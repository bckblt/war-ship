extends Node
## Stay near the eastern trade lane. Only the helm and the shared cannon can move or fire.

const Battle := preload("res://combat/combat_test.gd")
const Helm := preload("res://voyage/helm.gd")
const Cannon := preload("res://combat/cannon.gd")
const Aim := Cannon.Aim
const Side := Aim.Broadside
const ID := &"patrol_corvette"
enum State { GUARD, APPROACH, ALIGN, BLOCKED, SALVO, RELOAD, RETREAT }
const LABELS := ["", "TAKİP", "BORDA", "BEKLE", "ATEŞ", "DOLUM", "DÖNÜŞ"]

@export var zone_radius_m := 100.0
@export var sight_m := 86.0
@export var lose_m := 114.0
var ship: BaseShip
var hull: Battle.HullCombat.Hull
var cannon: Cannon
var aim: Aim
var battle: Battle
var center: Vector2
var marks: Array[Vector2]
var target := 0
var tracking := false
var on_station := false
var board := Side.NONE
var state := State.GUARD:
	set(value):
		state = value
		hull.intent = LABELS[value]


func setup(world: Battle) -> void:
	battle = world
	center = Helm.xz(battle.player.global_position) + Vector2(154, 34)
	marks = [center + Vector2(6, -68), center + Vector2(6, 62)]
	ship = Helm.spawn(world, "Patrol", Battle.CORVETTE_INDEX, ID, center + Vector2(6, 36), PI)
	ship.wind_alignment_enabled = true
	hull = battle.combat.register(ship, Battle.HullCombat.Source.BOT, 240)
	battle.track_bot(hull, "DEVRİYE")
	aim = battle.get_node("BroadsideAim")
	cannon = Cannon.new()
	cannon.name = "PatrolCannon"
	battle.add_child(cannon)
	cannon.ammunition = 48
	cannon.chain_ammunition = 12
	cannon.fire_ammunition = 12
	cannon.setup(ship)
	cannon.impacted.connect(battle.combat.apply_impact)
	battle.get_node("CombatHUD/ShotFeedback").watch(cannon)


func _physics_process(delta: float) -> void:
	if not hull.afloat():
		set_physics_process(false)
		return
	var here := Helm.xz(ship.global_position)
	var retreat := hull.heavy_damage() or cannon.total_rounds() == 0
	if battle.player_hull.afloat() and not retreat:
		var enemy := Helm.xz(battle.player.global_position)
		var limit := lose_m if tracking else sight_m
		if enemy.distance_to(center) <= zone_radius_m and here.distance_to(center) <= zone_radius_m and here.distance_to(enemy) <= limit:
			if on_station:
				on_station = false
				target = 1 - target
			if ship.anchor_controller.state == AnchorController.State.HOLDING:
				ship.anchor_controller.toggle()
			tracking = true
			_engage(enemy - here, delta)
			return
	tracking = false
	board = Side.NONE
	state = State.RETREAT if retreat else State.GUARD
	var course := marks[target] - here
	# Leave room for the Corvette to coast while furling and dropping anchor.
	# Hold the watch here until the next chase, then return to the opposite post.
	if course.length() < 40.0:
		on_station = true
	var anchor := ship.anchor_controller
	if on_station:
		if anchor.state == AnchorController.State.STOWED and anchor.sails_furled():
			anchor.toggle()
		Helm.steer(ship, course, 0, delta)
	else:
		if anchor.state == AnchorController.State.HOLDING:
			anchor.toggle()
		Helm.steer(ship, course, 1, delta)


func _engage(offset: Vector2, delta: float) -> void:
	# Keep the opening iron/fire pair. Use the chain reserve against deployed sails.
	if cannon.fire_ammunition > 0 and cannon.total_rounds() < 72:
		cannon.selected = Cannon.Ammo.FIRE
	elif cannon.chain_ammunition > 0 and (cannon.ammunition == 0 or (
			cannon.fire_ammunition == 0 and not battle.player.anchor_controller.sails_furled())):
		cannon.selected = Cannon.Ammo.CHAIN
	else:
		cannon.selected = Cannon.Ammo.IRON
	var forward := Helm.bow_of(ship)
	var bow := Vector3(forward.x, 0, forward.y)
	var line := Vector3(offset.x, 0, offset.y)
	var nearest := aim.board_for(bow, line)
	var solution := aim.classify(bow, line)
	var direction := offset.normalized()
	if cannon.salvo_size(nearest) > 0:
		board = nearest
	elif cannon.salvo_size(-nearest) > 0:
		board = -nearest as Aim.Broadside
	else:
		state = State.RELOAD
		Helm.steer(ship, direction.rotated(-nearest * PI * 0.5), 2, delta)
		return
	if offset.length() > aim.range_m(board) + 12.0:
		state = State.APPROACH
		Helm.steer(ship, direction, 2, delta)
		return
	# Put the selected battery normal on the line of sight. Start turning before range.
	var course := direction.rotated(-board * PI * 0.5)
	if solution == Aim.State.READY and nearest == board:
		var point := Vector3(battle.player.global_position.x, ship.ocean.global_position.y, battle.player.global_position.z)
		if cannon.clear_battery(board, battle.player, point):
			state = State.SALVO
			cannon.fire(ID, board, point)
		else:
			state = State.BLOCKED
	else:
		state = State.ALIGN
	Helm.steer(ship, course, 1, delta)
