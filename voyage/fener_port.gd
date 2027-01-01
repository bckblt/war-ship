extends Node3D
## One local captain per encounter. Cargo settlement belongs to the voyage result handler.

const Combat := preload("res://combat/combat_test.gd")
const Coast := preload("res://voyage/coast.gd")
const DURATION := 30.0
const ROUTE := &"fener"
signal exit_requested(raid_id: int, captain_id: StringName, route: StringName)

@onready var bay: Area3D = $Bay
@onready var trade: Area3D = $TradePier
@onready var coast: Coast = $Coast
var battle: Combat
var raid_id: int
var elapsed := 0.0
var inside := false
var at_trade := false
var requested := false
var trading := false:
	set(value):
		trading = value
		if battle != null:
			battle.player_hull.shore_action = value
		if value:
			_reset()


func setup(scene: Combat, raid: int) -> void:
	battle = scene
	raid_id = raid
	global_position = scene.player.global_position + Vector3.FORWARD * 78.0
	global_position.y = scene.player.ocean.global_position.y
	if scene.player.anchor_controller != null:
		scene.player.anchor_controller.state_changed.connect(_anchor_changed)
	scene.combat.sunk.connect(_on_loss)
	coast.build(bay, trade, scene.salvage._height)


func offset_to(zone: Area3D) -> Vector2:
	var delta := zone.global_position - battle.player.global_position
	return Vector2(delta.x, delta.z)


func _within(zone: Area3D) -> bool:
	# A bowsprit touching the volume is insufficient. Count the hull origin in XZ.
	return zone.overlaps_body(battle.player) and offset_to(zone).length() <= zone.get_node("Boundary").shape.radius


func _anchor_changed(state: int) -> void:
	if state != AnchorController.State.HOLDING:
		_reset()


func _on_loss(loss: Combat.HullCombat.Loss) -> void:
	if loss.ship_id == battle.player_hull.ship_id:
		inside = false
		at_trade = false
		_reset()


func _reset() -> void:
	elapsed = 0.0
	coast.light(false)


func _physics_process(delta: float) -> void:
	if requested or battle == null or not battle.player_hull.afloat():
		return
	inside = _within(bay)
	at_trade = _within(trade)
	var anchor := battle.player.anchor_controller
	if not inside or at_trade or trading or anchor == null or anchor.state != AnchorController.State.HOLDING:
		_reset()
		return
	coast.light(true)
	elapsed += delta
	if elapsed + 0.000001 < DURATION:
		return
	requested = true
	_reset()
	exit_requested.emit(raid_id, battle.player_hull.ship_id, ROUTE)
