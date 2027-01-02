extends Node

signal exit_requested(raid_id: int, captain_id: StringName, route: StringName)

enum State { PREPARING, AT_SEA, RESOLVED }
const SUNK := &"sunk"
const MENU := preload("res://voyage/Menu.tscn")
const Results := preload("res://voyage/results.gd")
const Merchant := preload("res://voyage/merchant.gd")
const Patrol := preload("res://voyage/patrol.gd")
const ChainCut := preload("res://voyage/chain_cut.gd")
const FenerPort := preload("res://voyage/fener_port.gd")
const Strait := preload("res://voyage/strait.gd")
const PORT := preload("res://voyage/FenerPort.tscn")
const Manifest := preload("res://voyage/manifest.gd")
const Dock := preload("res://voyage/dock.gd")
const Battle := preload("res://combat/combat_test.gd")
@export var encounter: PackedScene = preload("res://combat/CombatTest.tscn")
@export var reverse_merchant_route := false
var merchant: Merchant
var patrol: Patrol
var manifest := Manifest.new()
var battle: Battle
var chain_cut: ChainCut
var port: FenerPort
var strait: Strait
var exit_route: StringName
var launching := false
var state := State.PREPARING
var result_layer: CanvasLayer
@onready var dock: Dock = $Menu/Dock


func _ready() -> void:
	_setup_dock()


func _setup_dock() -> void:
	dock.setup(manifest)
	dock.depart.connect(launch)


func launch() -> void:
	if launching or state != State.PREPARING:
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
			state = State.AT_SEA
			battle.combat.sunk.connect(_on_loss)
			var controls: RichTextLabel = battle.get_node("CombatHUD/Controls")
			controls.text = controls.text.replace("Backspace[/color]  Yeniden başlat", "C[/color]  Zinciri kes")
			controls.text += "       [color=#7dd6c8]1 / 2[/color]  Demir / Zincir"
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
			merchant = Merchant.new()
			merchant.name = "MerchantPilot"
			battle.add_child(merchant)
			merchant.setup(battle, reverse_merchant_route)
			patrol = Patrol.new()
			patrol.name = "PatrolPilot"
			battle.add_child(patrol)
			patrol.setup(battle)
			$Menu.queue_free()
			launching = false
			return
	if world != null:
		world.free()
	launching = false
	dock.refresh("Sefer açılamadı. Yükün depoda kaldı.")


func _request_exit(raid: int, captain: StringName, route: StringName) -> void:
	if route != FenerPort.ROUTE and route != Strait.ROUTE:
		return
	_queue_result(raid, captain, route)


func _on_loss(loss: Battle.HullCombat.Loss) -> void:
	_queue_result(loss.raid_id, loss.ship_id, SUNK)


func _queue_result(raid: int, captain: StringName, route: StringName) -> void:
	if state != State.AT_SEA or raid != manifest.raid_id or captain != battle.player_hull.ship_id:
		return
	if exit_route.is_empty():
		exit_route = route
		# Even when the exit signal comes first, allow lethal hits in this step.
		_resolve.call_deferred(raid, captain)


func _resolve(raid: int, captain: StringName) -> void:
	if state != State.AT_SEA or raid != manifest.raid_id or captain != battle.player_hull.ship_id:
		return
	state = State.RESOLVED
	chain_cut.cancel()
	chain_cut.process_mode = Node.PROCESS_MODE_DISABLED
	port.set_physics_process(false)
	strait.set_physics_process(false)
	manifest.settle(battle)
	if not manifest.ship_owned:
		exit_route = SUNK
		# Let the P07 sinking animation finish before showing the loss.
		await battle.player.tree_exited
	else:
		exit_requested.emit(raid, captain, exit_route)
	battle.process_mode = Node.PROCESS_MODE_DISABLED
	for layer in battle.find_children("*", "CanvasLayer", true, false):
		layer.hide()
	result_layer = CanvasLayer.new()
	result_layer.layer = 30
	add_child(result_layer)
	var results := Results.new()
	result_layer.add_child(results)
	results.setup(manifest, exit_route == FenerPort.ROUTE)
	results.closed.connect(_close_results, CONNECT_ONE_SHOT)


func _close_results() -> void:
	result_layer.queue_free()
	battle.queue_free()
	result_layer = null
	battle = null
	merchant = null
	patrol = null
	chain_cut = null
	port = null
	strait = null
	exit_route = &""
	manifest.return_to_dock()
	state = State.PREPARING
	add_child(MENU.instantiate())
	dock = $Menu/Dock
	_setup_dock()
