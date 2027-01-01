extends Node3D
## The launcher stays in the world, so neither the ship's turn nor its roll moves a shot in flight.

const Aim := preload("res://combat/broadside_aim.gd")
const Shot := preload("res://combat/iron_shot.gd")
const BALL := preload("res://combat/IronShot.tscn")
# Center of the end ring in the Corvette's shared NavalCannon mesh coordinates.
const MUZZLE := Vector3(0.0, 0.5913, -0.9984)

signal fired(shot: Shot)
signal impacted(hit: Shot.Impact)

@export_range(1.0, 200.0, 0.5, "suffix:m/s") var muzzle_speed := 32.0
@export_range(0.1, 50.0, 0.01, "suffix:m/s²") var gravity := 9.81
@export_range(0.1, 15.0, 0.1, "suffix:s") var lifetime := 6.0

var _player: BaseShip
var _port: MeshInstance3D
var _starboard: MeshInstance3D
var _ocean: OceanWater
var _provider: WeatherController


func setup(player: BaseShip, aim: Aim) -> void:
	_player = player
	_ocean = player.ocean
	_provider = player.ocean_provider
	var guns := player.get_node("ShipModel/Ship_Tier3_Corvette/Cannons")
	_port = guns.get_node("Cannon_Port_6")
	_starboard = guns.get_node("Cannon_Starboard_6")
	aim.fire_requested.connect(_fire)


func _fire(ship_id: StringName, side: Aim.Broadside, aim_point: Vector3) -> void:
	if not is_instance_valid(_player) or ship_id != _player.get_meta(&"combat_id"):
		return
	if side != Aim.Broadside.PORT and side != Aim.Broadside.STARBOARD:
		return
	var gun := _port if side == Aim.Broadside.PORT else _starboard
	var muzzle := gun.global_transform * MUZZLE
	var shot := BALL.instantiate() as Shot
	add_child(shot)
	shot.launch(_player, muzzle, _initial_velocity(aim_point - muzzle), gravity, lifetime, _surface_height)
	shot.impacted.connect(impacted.emit, CONNECT_ONE_SHOT)
	fired.emit(shot)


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
