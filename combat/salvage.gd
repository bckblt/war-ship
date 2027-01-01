extends Node3D
## Cargo dictionaries are keyed by permanent crate ID. A loss is a snapshot, never a live owner.

const Combat := preload("res://combat/hull_combat.gd")
const Wreck := preload("res://combat/wreck.gd")
const NAMES := {&"wood": "Odun", &"cloth": "Bez", &"rope": "Halat", &"salt": "Tuz", &"tea": "Çay"}

const DEFAULT_CAPACITY := 5
@export_range(1, 1000, 1) var capacity := DEFAULT_CAPACITY
var wrecks: Dictionary[String, Wreck] = {}
var captain: Combat.Hull
var _battle: Combat
var _ocean: OceanWater
var _provider: WeatherController


func setup(battle: Combat, player: Combat.Hull, brig: Combat.Hull) -> void:
	_battle = battle
	captain = player
	var ship := player.body as BaseShip
	_ocean = ship.ocean
	_provider = ship.ocean_provider
	var prefix := "%d/%s/" % [battle.get_instance_id(), brig.ship_id]
	brig.cargo = {
		prefix + "1": {"kind": &"wood", "units": 4, "space": 3},
		prefix + "2": {"kind": &"cloth", "units": 6, "space": 2},
		prefix + "3": {"kind": &"rope", "units": 2, "space": 2},
	}


func key_for(loss: Combat.Loss) -> String:
	return "%d/%s" % [loss.raid_id, loss.ship_id]


func from_loss(loss: Combat.Loss) -> Wreck:
	if loss.raid_id != _battle.get_instance_id():
		return null
	var key := key_for(loss)
	if wrecks.has(key):
		return wrecks[key]
	var hull: Combat.Hull = _battle.hulls.get(loss.ship_id)
	if hull == null or hull.afloat():
		return null
	var wreck := Wreck.new()
	wreck.key = key
	wreck.crates = loss.cargo.duplicate(true)
	hull.cargo = {}
	wrecks[key] = wreck
	add_child(wreck)
	wreck.setup(loss.position, _height)
	return wreck


func _height(p: Vector2) -> float:
	if _provider != null:
		return _provider.sampler.sample_surface(p, _provider.clock.simulation_time_s).height_m
	return _ocean.global_position.y + WaterHeight.get_height(p, _ocean.ocean_time)


func used() -> int:
	var total := 0
	for crate in captain.cargo.values():
		total += crate.space
	return total


func can_transfer(wreck: Wreck, id: String) -> bool:
	if not captain.afloat() or not is_instance_valid(wreck) or wreck.is_queued_for_deletion():
		return false
	if wrecks.get(wreck.key) != wreck or not wreck.visible or not wreck.crates.has(id) or captain.cargo.has(id):
		return false
	var crate: Dictionary = wreck.crates[id]
	return crate.space > 0 and crate.units > 0 and used() + crate.space <= capacity


func transfer(wreck: Wreck, id: String) -> bool:
	if not can_transfer(wreck, id):
		return false
	# No callbacks or waits between checking ownership and moving the whole crate.
	var crate: Dictionary = wreck.crates[id]
	wreck.crates.erase(id)
	captain.cargo[id] = crate
	wreck.remove_crate(id)
	return true
