extends Node3D
## A finite lane measured from the eastern gate. Only velocity over ground counts.

const Combat := preload("res://combat/combat_test.gd")
const ROUTE := &"open_sea"
const DURATION := 20.0
const LENGTH := 260.0
const HALF_WIDTH := 34.0
const OUTWARD := Vector2.LEFT
const MIN_SPEED := 0.5 # m/s along the lane, to reject wave jitter

signal exit_requested(raid_id: int, captain_id: StringName, route: StringName)

var battle: Combat
var raid_id: int
var inside := false
var requested := false
var elapsed := 0.0
var reset_notice := 0.0
var along := 0.0
var cross_track := 0.0
var speed := 0.0
var course_error := 0.0


func setup(scene: Combat, raid: int, entrance: Vector3) -> void:
	battle = scene
	raid_id = raid
	global_position = entrance
	scene.combat.sunk.connect(_on_loss)


func _on_loss(loss: Combat.HullCombat.Loss) -> void:
	if loss.ship_id == battle.player_hull.ship_id:
		inside = false
		elapsed = 0.0


func _physics_process(delta: float) -> void:
	if requested or not battle.player_hull.afloat():
		return
	var ship := battle.player
	var offset := ship.global_position - global_position
	var displacement := Vector2(offset.x, offset.z)
	along = displacement.dot(OUTWARD)
	cross_track = displacement.cross(OUTWARD)
	inside = along >= 0.0 and along <= LENGTH and absf(cross_track) <= HALF_WIDTH
	var motion := Vector2.ZERO if ship.freeze else Vector2(ship.linear_velocity.x, ship.linear_velocity.z)
	speed = motion.dot(OUTWARD)
	course_error = rad_to_deg(motion.angle_to(OUTWARD)) if motion.length() >= MIN_SPEED else 0.0
	if not inside:
		reset_notice = 3.0 if elapsed > 0.0 else maxf(0.0, reset_notice - delta)
		elapsed = 0.0
		return
	reset_notice = 0.0
	if speed < MIN_SPEED:
		return
	elapsed += delta
	if elapsed + 0.000001 >= DURATION:
		elapsed = DURATION
		requested = true
		exit_requested.emit(raid_id, battle.player_hull.ship_id, ROUTE)
