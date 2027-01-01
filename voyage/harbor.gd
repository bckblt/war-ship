extends Node

signal exit_requested(raid_id: int, captain_id: StringName, route: StringName)

const FenerPort := preload("res://voyage/fener_port.gd")
const PORT := preload("res://voyage/FenerPort.tscn")
const Manifest := preload("res://voyage/manifest.gd")
const Dock := preload("res://voyage/dock.gd")
const Battle := preload("res://combat/combat_test.gd")
@export var encounter: PackedScene = preload("res://combat/CombatTest.tscn")
var manifest := Manifest.new()
var battle: Battle
var port: FenerPort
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
			port.exit_requested.connect(exit_requested.emit)
			port.setup(battle, manifest.raid_id)
			$Menu.queue_free()
			launching = false
			return
	if world != null:
		world.free()
	launching = false
	dock.refresh("Sefer açılamadı. Yükün depoda kaldı.")
