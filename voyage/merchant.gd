extends Node
## The pilot owns only the orders. Wind, water, rig and rudder drive the Brig.

const Battle := preload("res://combat/combat_test.gd")
const Helm := preload("res://voyage/helm.gd")
const ID := &"merchant_brig"
const BRIG := 1
const MARKS := [Vector2(86, 48), Vector2(86, -18)]
const ARRIVAL_M := 12.0
const APPROACH_M := 30.0
signal passed(mark: int, distance_m: float)

@export_range(10.0, 200.0, 1.0) var danger_m := 54.0
@export_range(10.0, 300.0, 1.0) var safe_m := 78.0
@export_range(0.0, 30.0, 0.5) var clear_seconds := 4.0
var fleeing := false
var escape_course := Vector2.ZERO
var retries := 0
var _battle: Battle
var _clear_time := 0.0
var _trial_time := 0.0
var _trial_start := Vector2.ZERO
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
	ship = Helm.spawn(battle, "Merchant", BRIG, ID, start, deg_to_rad(15.0 if reverse else 165.0))
	sails = ship.sail_controller
	_battle = battle
	battle.combat.damaged.connect(_on_damage)
	hull = battle.combat.register(ship, Battle.HullCombat.Source.BOT, 160)
	battle.track_bot(hull, "TÜCCAR")
	var prefix := "%d/%s/" % [battle.combat.get_instance_id(), ID]
	hull.cargo[prefix + "1"] = {"kind": &"cloth", "units": 6, "space": 2}
	hull.cargo[prefix + "2"] = {"kind": &"tea", "units": 1, "space": 2}


func _physics_process(delta: float) -> void:
	if not hull.afloat():
		set_physics_process(false)
		return
	var here := Helm.xz(ship.global_position)
	if _danger(here, delta):
		return
	if arrived:
		if sails.target_stage > 0:
			sails.step_stage(-1)
		elif ship.anchor_controller.state == AnchorController.State.STOWED and ship.anchor_controller.sails_furled():
			ship.anchor_controller.toggle()
		return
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
	error_deg = Helm.steer(ship, offset, stage, delta)


func _on_damage(hit: Battle.HullCombat.Damage) -> void:
	if hit.ship_id == ID and hull.afloat() and hit.attacker_id == Battle.PLAYER_ID:
		_flee()


func _flee() -> void:
	_clear_time = 0.0
	if fleeing:
		return
	fleeing = true
	arrived = false
	ship.wind_alignment_enabled = true
	hull.intent = "KAÇIŞ"
	escape_course = Vector2.ZERO
	retries = 0


func _resume(here: Vector2) -> void:
	fleeing = false
	ship.wind_alignment_enabled = false
	hull.intent = ""
	# Keep the current leg unless we have already passed its end while evading.
	var next := target + step
	if next >= 0 and next < marks.size() and (here - marks[target]).dot(marks[next] - marks[target]) >= 0:
		target = next
	if (here - marks[target]).dot(marks[1] - marks[0]) * step > ARRIVAL_M:
		# Beyond the last delivery point, turn onto the return leg.
		step = -step


func _danger(here: Vector2, delta: float) -> bool:
	if not _battle.player_hull.afloat():
		if fleeing:
			_resume(here)
		return false
	var away := here - Helm.xz(_battle.player.global_position)
	var distance := away.length()
	var gun := _battle.get_node("Cannon")
	if distance <= danger_m and (gun.ammunition > 0 or gun.chain_ammunition > 0):
		_flee()
	if not fleeing:
		return false
	if distance >= maxf(safe_m, danger_m + 1.0):
		_clear_time += delta
		if _clear_time + 0.000001 >= clear_seconds:
			_resume(here)
			return false
	else:
		_clear_time = 0.0
	var anchor := ship.anchor_controller
	if anchor.state == AnchorController.State.HOLDING:
		anchor.toggle()
	if anchor.sails_locked():
		return true
	var wind := Helm.wind_at(ship)
	var direction := away.normalized()
	_trial_time += delta
	var stalled := _trial_time >= 6.0 and (here - _trial_start).dot(escape_course) < 1.5
	if stalled:
		retries += 1
	if escape_course.is_zero_approx() or stalled or escape_course.dot(direction) < 0.05 or escape_course.dot(wind) < -0.65:
		escape_course = _choose_course(direction, wind, stalled)
		_trial_time = 0.0
		_trial_start = here
	elif _trial_time >= 6.0:
		_trial_time = 0.0
		_trial_start = here
	error_deg = Helm.steer(ship, escape_course, 4, delta)
	return true


func _choose_course(away: Vector2, wind: Vector2, stalled: bool) -> Vector2:
	var bow := Helm.bow_of(ship)
	var best := -INF
	var result := bow
	if away.is_zero_approx():
		away = bow
	for degrees in [0, 20, -20, 40, -40, 60, -60, 80, -80]:
		var candidate := away.rotated(deg_to_rad(degrees))
		if candidate.dot(wind) < -0.60 or (stalled and candidate.dot(escape_course) > 0.96):
			continue
		var score := candidate.dot(away) + 0.55 * candidate.dot(wind) + 0.45 * candidate.dot(bow)
		if score > best:
			best = score
			result = candidate
	return result
