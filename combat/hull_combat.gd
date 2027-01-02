extends Node
## One registry per local encounter. Keep attribution even after a shooter has sunk.

const Shot := preload("res://combat/iron_shot.gd")
enum Source { PLAYER, BOT }

const FIRE_INTERVAL := 2.0
const INITIAL_TICKS := 4
const MAX_TICKS := 6

class Fire:
	var started_at := Engine.get_physics_frames()
	var shot_id: int
	var attacker_id: StringName
	var source: Source
	var ticks_left := INITIAL_TICKS
	var until_tick := FIRE_INTERVAL

	func remaining() -> float:
		return until_tick + (ticks_left - 1) * FIRE_INTERVAL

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
	var fire: Fire
	var rig: Area3D
	var _static_condition := 1.0

	func sail_condition() -> float:
		if is_instance_valid(body) and body is BaseShip and body.modifiers != null:
			return body.modifiers.sail_condition()
		return _static_condition

	func set_sail_condition(value: float) -> void:
		if is_instance_valid(body) and body is BaseShip and body.modifiers != null:
			body.modifiers.set_sail_condition(value)
		else:
			_static_condition = clampf(value, 0.0, 1.0)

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
	var burn_tick := false
	var rig_loss := 0.0
	var remaining: int

class Loss:
	var raid_id: int
	var ship_id: StringName
	var position: Vector3
	var cargo: Dictionary
	var final_hit: Damage

signal damaged(damage: Damage)
signal sunk(loss: Loss)
signal fire_changed(hull: Hull)

@export_range(1, 10000, 1) var iron_damage := 10

@export_range(0.0, 1.0, 0.01) var chain_damage := 0.05
@export_range(1, 10000, 1) var fire_damage := 12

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
	if body is BaseShip or body.has_node("ShipModel"):
		hull.rig = _rig_target(body, hull.ship_id)
	return hull


# A non-solid envelope around the lower yards. The original hull stays intact.
func _rig_target(body: PhysicsBody3D, id: StringName) -> Area3D:
	var area := Area3D.new()
	area.name = "RigTarget"
	area.monitoring = false
	area.collision_layer = 1 << 9
	area.collision_mask = 0
	area.set_meta(&"combat_id", id)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var tier: int = body.physics_config.tier if body is BaseShip and body.physics_config != null else 2
	box.size = Vector3(9, 13, 17) if tier == 1 else Vector3(12, 18, 23) if tier == 2 else Vector3(14, 22, 29)
	shape.shape = box
	shape.position.y = 7.0 + box.size.y * 0.5
	area.add_child(shape)
	body.add_child(area)
	return area


func apply_impact(hit: Shot.Impact) -> bool:
	if hit == null or not hit.position.is_finite():
		return false
	var chain := hit.ammo == Shot.Ammo.CHAIN and hit.kind == Shot.Kind.RIG and chain_damage > 0
	var iron := hit.ammo == Shot.Ammo.IRON and hit.kind == Shot.Kind.HULL and iron_damage > 0
	var incendiary := hit.ammo == Shot.Ammo.FIRE and hit.kind == Shot.Kind.HULL and fire_damage > 0
	if not (iron or chain or incendiary) or hit.shot_id <= 0 or damage_by_shot.has(hit.shot_id):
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
	damage.amount = iron_damage if iron else 0
	damage_by_shot[hit.shot_id] = damage
	if chain:
		damage.rig_loss = minf(victim.sail_condition(), chain_damage)
	if incendiary:
		if victim.fire == null:
			var fire := Fire.new()
			fire.shot_id = hit.shot_id
			fire.attacker_id = attacker.ship_id
			fire.source = attacker.source
			victim.fire = fire
			fire_changed.emit(victim)
		else:
			# One clock per hull. Never postpone a tick or replace the ignition owner.
			victim.fire.ticks_left = mini(MAX_TICKS, victim.fire.ticks_left + 1)
	_apply_damage(victim, damage)
	return true


func extinguish(victim: Hull) -> bool:
	if victim.fire == null:
		return false
	victim.fire = null
	fire_changed.emit(victim)
	return true


func _physics_process(delta: float) -> void:
	for victim: Hull in hulls.values():
		var fire := victim.fire
		# Projectiles may resolve before or after this node in the ignition frame.
		if fire == null or fire.started_at == Engine.get_physics_frames():
			continue
		if not victim.afloat() or not is_instance_valid(victim.body):
			extinguish(victim)
			continue
		fire.until_tick -= delta
		if fire.until_tick > 0.000001:
			continue
		fire.until_tick += FIRE_INTERVAL
		fire.ticks_left -= 1
		var damage := Damage.new()
		damage.shot_id = fire.shot_id
		damage.burn_tick = true
		damage.ship_id = victim.ship_id
		damage.attacker_id = fire.attacker_id
		damage.first_attacker_id = victim.first_attacker_id
		damage.source = fire.source
		damage.position = victim.body.global_position
		damage.amount = fire_damage
		_apply_damage(victim, damage)
		if fire.ticks_left == 0 and victim.fire == fire:
			extinguish(victim)


func _apply_damage(victim: Hull, damage: Damage) -> void:
	# Shore protection depends on current activity and the saved damage owner.
	var floor_hp := 1 if victim.shore_action and damage.source == Source.BOT else 0
	damage.amount = clampi(damage.amount, 0, victim.health - floor_hp)
	victim.health -= damage.amount
	damage.remaining = victim.health
	if damage.rig_loss > 0:
		victim.set_sail_condition(victim.sail_condition() - damage.rig_loss)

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
		if victim.rig != null:
			victim.rig.queue_free()
		extinguish(victim)
	damaged.emit(damage)
	if loss != null:
		sunk.emit(loss)
