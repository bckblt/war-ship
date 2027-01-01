extends Node

signal exit_requested(raid_id: int, captain_id: StringName, route: StringName)

const ChainCut := preload("res://voyage/chain_cut.gd")
const FenerPort := preload("res://voyage/fener_port.gd")
const Strait := preload("res://voyage/strait.gd")
const PORT := preload("res://voyage/FenerPort.tscn")
const Manifest := preload("res://voyage/manifest.gd")
const Dock := preload("res://voyage/dock.gd")
const Battle := preload("res://combat/combat_test.gd")
@export var encounter: PackedScene = preload("res://combat/CombatTest.tscn")
var manifest := Manifest.new()
var battle: Battle
var chain_cut: ChainCut
var port: FenerPort
var strait: Strait
var exit_route: StringName
var launching := false
@onready var dock: Dock = $Menu/Dock


func _ready() -> void:
	dock.setup(manifest)
	dock.depart.connect(launch)


func launch() -> void:
	if launching or manifest.raid_id != 0:
		return
	var reason := manifest.problem()
	if not reason.is_empty():
		dock.refresh(reason)
		return
	launching = true
	# Finish handling the GUI event before installing any sailing controls.
	_open_sea.call_deferred()


func _open_sea() -> void:
	var world := encounter.instantiate() if encounter != null and encounter.can_instantiate() else null
	if world is Battle:
		add_child(world)
		if manifest.embark(world):
			battle = world
			port = PORT.instantiate()
			battle.add_child(port)
			port.exit_requested.connect(_request_exit)
			port.setup(battle, manifest.raid_id)
			strait = Strait.new()
			strait.name = "Strait"
			strait.process_physics_priority = 50
			battle.add_child(strait)
			strait.exit_requested.connect(_request_exit)
			strait.setup(battle, manifest.raid_id, port.global_position + Vector3.LEFT * 90.0)
			port.coast.mark_strait(strait)
			port.get_node("Guidance/PortHUD").strait = strait
			chain_cut = ChainCut.new()
			battle.add_child(chain_cut)
			port.get_node("Guidance/PortHUD").chain_cut = chain_cut
			$Menu.queue_free()
			launching = false
			return
	if world != null:
		world.free()
	launching = false
	dock.refresh("Sefer açılamadı. Yükün depoda kaldı.")


func _request_exit(raid: int, captain: StringName, route: StringName) -> void:
	# Both routes share a single outcome for the current captain.
	if not exit_route.is_empty() or raid != manifest.raid_id or captain != battle.player_hull.ship_id:
		return
	if not battle.player_hull.afloat():
		return
	exit_route = route
	chain_cut.cancel()
	chain_cut.process_mode = Node.PROCESS_MODE_DISABLED
	port.set_physics_process(false)
	strait.set_physics_process(false)
	exit_requested.emit(raid, captain, route)
