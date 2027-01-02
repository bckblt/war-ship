extends Node3D
## The launcher stays in the world, so neither the ship's turn nor its roll moves a shot in flight.

const Aim := preload("res://combat/broadside_aim.gd")
const Shot := preload("res://combat/iron_shot.gd")
const BALL := preload("res://combat/IronShot.tscn")
# Center of the end ring in the Corvette's shared NavalCannon mesh coordinates.
const MUZZLE := Vector3(0.0, 0.5913, -0.9984)
# Work out from midships so even the last few rounds form a centered group.
const GUN_ORDER := [6, 7, 5, 8, 4, 9, 3, 10, 2, 11, 1, 12]

class Battery:
	var guns: Array[MeshInstance3D] = []
	var remaining := 0.0

	func is_ready() -> bool:
		return remaining <= 0.0

	func advance(delta: float) -> void:
		remaining = maxf(0.0, remaining - delta)
		if is_zero_approx(remaining):
			remaining = 0.0

signal salvo_fired(side: Aim.Broadside, shots: Array[Shot])
signal fired(shot: Shot)
signal impacted(hit: Shot.Impact)

## Shared lockers, independent reloads. Capture the selection before the first signal.
const Ammo := Shot.Ammo
const RIG_AIM_M := 15.0
var selected := Ammo.IRON
@export_range(0, 9999, 1) var chain_ammunition := 12
@export_range(0, 9999, 1) var fire_ammunition := 12
@export_range(0, 9999, 1) var ammunition := 72
@export_range(0.1, 60.0, 0.1, "suffix:s") var reload_seconds := 8.0
@export_range(1.0, 200.0, 0.5, "suffix:m/s") var muzzle_speed := 32.0
@export_range(0.1, 50.0, 0.01, "suffix:m/s²") var gravity := 9.81
@export_range(0.1, 15.0, 0.1, "suffix:s") var lifetime := 6.0

var port := Battery.new()
var starboard := Battery.new()
var _player: BaseShip
var _ocean: OceanWater
var _provider: WeatherController


func setup(player: BaseShip, aim: Aim = null) -> void:
	_player = player
	_ocean = player.ocean
	_provider = player.ocean_provider
	var guns := player.get_node("ShipModel/Ship_Tier3_Corvette/Cannons")
	for number in GUN_ORDER:
		port.guns.append(guns.get_node("Cannon_Port_%d" % number))
		starboard.guns.append(guns.get_node("Cannon_Starboard_%d" % number))
	if aim != null:
		aim.fire_requested.connect(fire)


func _physics_process(delta: float) -> void:
	port.advance(delta)
	starboard.advance(delta)


func battery(side: Aim.Broadside) -> Battery:
	match side:
		Aim.Broadside.PORT: return port
		Aim.Broadside.STARBOARD: return starboard
	return null


func available() -> int:
	match selected:
		Ammo.IRON: return ammunition
		Ammo.CHAIN: return chain_ammunition
		Ammo.FIRE: return fire_ammunition
	return 0


func total_rounds() -> int:
	return ammunition + chain_ammunition + fire_ammunition


func salvo_size(side: Aim.Broadside) -> int:
	var bank := battery(side)
	if not is_instance_valid(_player) or not _player.has_meta(&"combat_id") or bank == null or not bank.is_ready():
		return 0
	return clampi(available(), 0, bank.guns.size())


func fire(ship_id: StringName, side: Aim.Broadside, aim_point: Vector3) -> void:
	var count := salvo_size(side)
	if count == 0 or ship_id != _player.get_meta(&"combat_id"):
		return
	# Commit the entire order before the first shot can notify any listeners.
	var bank := battery(side)
	var ammo := selected
	if ammo == Ammo.CHAIN:
		chain_ammunition -= count
		aim_point.y += RIG_AIM_M
	elif ammo == Ammo.FIRE:
		fire_ammunition -= count
	else:
		ammunition -= count
	bank.remaining = reload_seconds

	var muzzles := _muzzles(bank, count)
	var center := Vector3.ZERO
	for point in muzzles:
		center += point
	center /= count

	# Aim the middle of the pattern at the cursor, keeping the barrels parallel in XZ.
	var shots: Array[Shot] = []
	for muzzle in muzzles:
		var offset := aim_point - center
		offset.y = aim_point.y - muzzle.y
		shots.append(_launch(muzzle, offset, ammo))
	salvo_fired.emit(side, shots)


func _muzzles(bank: Battery, count: int) -> PackedVector3Array:
	var points := PackedVector3Array()
	for i in count:
		points.append(bank.guns[i].global_transform * MUZZLE)
	return points


# Check each parallel shot, including the outer guns, before committing a bot salvo.
func clear_battery(side: Aim.Broadside, target: PhysicsBody3D, point: Vector3) -> bool:
	var count := salvo_size(side)
	if count == 0:
		return false
	var points := _muzzles(battery(side), count)
	var center := Vector3.ZERO
	for muzzle in points:
		center += muzzle
	var offset := point - center / count
	var space := get_world_3d().direct_space_state
	var ray := Shot.flight_ray(_player, selected)
	if selected == Ammo.CHAIN:
		point.y += RIG_AIM_M
	for muzzle in points:
		offset.y = point.y - muzzle.y
		var v := _initial_velocity(offset)
		var flight := Vector2(offset.x, offset.z).length() / maxf(0.01, Vector2(v.x, v.z).length())
		ray.from = muzzle
		for i in range(1, 9):
			var t := flight * i / 8.0
			ray.to = muzzle + v * t + Vector3.DOWN * (0.5 * gravity * t * t)
			var hit := space.intersect_ray(ray)
			if not hit.is_empty():
				if hit.collider != target and hit.collider != target.get_node_or_null("RigTarget"):
					return false
				break
			ray.from = ray.to
	return true


func _launch(muzzle: Vector3, offset: Vector3, ammo: Ammo) -> Shot:
	var shot := BALL.instantiate() as Shot
	add_child(shot)
	shot.launch(_player, muzzle, _initial_velocity(offset), gravity, lifetime, _surface_height, ammo)
	shot.impacted.connect(impacted.emit, CONNECT_ONE_SHOT)
	fired.emit(shot)
	return shot


func _initial_velocity(offset: Vector3) -> Vector3:
	var horizontal := Vector3(offset.x, 0.0, offset.z)
	var distance := horizontal.length()
	var speed_sq := muzzle_speed * muzzle_speed
	var discriminant := speed_sq * speed_sq - gravity * (gravity * distance * distance + 2.0 * offset.y * speed_sq)
	# Use the low arc when reachable. Beyond it, let a 45-degree shot fall short.
	var pitch := PI / 4.0
	if discriminant >= 0.0:
		pitch = atan2(speed_sq - sqrt(discriminant), gravity * distance)
	return muzzle_speed * (horizontal.normalized() * cos(pitch) + Vector3.UP * sin(pitch))


func _surface_height(point: Vector3) -> float:
	var xz := Vector2(point.x, point.z)
	if _provider != null:
		return _provider.sampler.sample_surface(xz, _provider.clock.simulation_time_s).height_m
	return _ocean.global_position.y + WaterHeight.get_height(xz, _ocean.ocean_time)
