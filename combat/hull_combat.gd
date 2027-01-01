extends Node
## One registry per local encounter. Keep attribution even after a shooter has sunk.

const Shot := preload("res://combat/iron_shot.gd")
enum Source { PLAYER, BOT }

class Hull:
	var body: PhysicsBody3D
	var ship_id: StringName
	var source: Source
	var maximum: int
	var health: int
	var cargo: Dictionary = {}
	var first_attacker_id: StringName
	var intent := ""
	var shore_action := false

	func afloat() -> bool:
		return health > 0

	func heavy_damage() -> bool:
		return afloat() and health * 10 <= maximum * 3

class Damage:
	var shot_id: int
	var ship_id: StringName
	var attacker_id: StringName
	var first_attacker_id: StringName
	var source: Source
	var position: Vector3
	var amount: int
	var remaining: int

class Loss:
	var raid_id: int
	var ship_id: StringName
	var position: Vector3
	var cargo: Dictionary
	var final_hit: Damage

signal damaged(damage: Damage)
signal sunk(loss: Loss)

@export_range(1, 10000, 1) var iron_damage := 10

var hulls: Dictionary[StringName, Hull] = {}
var damage_by_shot: Dictionary[int, Damage] = {}


func register(body: PhysicsBody3D, source: Source, max_health: int) -> Hull:
	var hull := Hull.new()
	hull.body = body
	hull.ship_id = body.get_meta(&"combat_id")
	hull.source = source
	hull.maximum = maxi(1, max_health)
	hull.health = hull.maximum
	hulls[hull.ship_id] = hull
	return hull


func apply_impact(hit: Shot.Impact) -> bool:
	if hit == null or hit.kind != Shot.Kind.HULL or not hit.position.is_finite():
		return false
	if hit.shot_id <= 0 or damage_by_shot.has(hit.shot_id) or iron_damage <= 0:
		return false
	var attacker: Hull = hulls.get(hit.shooter_id)
	var victim: Hull = hulls.get(hit.target_id)
	if attacker == null or victim == null or attacker == victim or not victim.afloat():
		return false
	if not is_instance_valid(victim.body):
		return false

	if victim.first_attacker_id.is_empty():
		victim.first_attacker_id = hit.shooter_id
	var damage := Damage.new()
	damage.shot_id = hit.shot_id
	damage.ship_id = victim.ship_id
	damage.attacker_id = hit.shooter_id
	damage.first_attacker_id = victim.first_attacker_id
	damage.source = attacker.source
	damage.position = hit.position
	damage.amount = mini(iron_damage, victim.health)
	if victim.shore_action and attacker.source == Source.BOT:
		damage.amount = mini(damage.amount, victim.health - 1)
	victim.health -= damage.amount
	damage.remaining = victim.health
	damage_by_shot[hit.shot_id] = damage

	# Commit the transition before notifying listeners, including reentrant callbacks.
	var loss: Loss
	if not victim.afloat():
		loss = Loss.new()
		loss.raid_id = get_instance_id()
		loss.ship_id = victim.ship_id
		loss.position = victim.body.global_position
		loss.cargo = victim.cargo.duplicate(true)
		loss.final_hit = damage
		victim.body.collision_layer = 0
		victim.body.collision_mask = 0
		victim.body.remove_meta(&"combat_id")
	damaged.emit(damage)
	if loss != null:
		sunk.emit(loss)
	return true
