extends Node3D
## Reuse the main scene's F3 rig. Only the corvette accepts sailing orders.

const StagedSails := preload("res://ocean_v2/sailing/staged_sail_controller.gd")
const HullCombat := preload("res://combat/hull_combat.gd")
const HullMeter := preload("res://combat/hull_meter.gd")
const Sinking := preload("res://combat/sinking.gd")
const Salvage := preload("res://combat/salvage.gd")
const Looting := preload("res://combat/looting.gd")
const PLAYER_ID := &"player_corvette"
const TARGET_ID := &"target_brig"
const CORVETTE_INDEX := 2

enum Order { OPEN_SAILS, CLOSE_SAILS, ANCHOR, STEER }

@export_enum("İskele:-1", "Sancak:1") var target_side := 1
## Horizontal distance between hull origins at spawn.
@export_range(15.0, 250.0, 1.0, "or_greater", "suffix:m") var target_distance_m := 42.0
@export_range(1, 10000, 1) var player_max_health := 240
@export_range(1, 10000, 1) var target_max_health := 160

var player: BaseShip
var player_hull: HullCombat.Hull
var target_hull: HullCombat.Hull
@onready var combat: HullCombat = $HullCombat
@onready var salvage: Salvage = $Salvage
@onready var looting: Looting = $Looting
@onready var target: StaticBody3D = $Target
@onready var _tag_anchor: Marker3D = $Target/TagAnchor
@onready var _tag: HullMeter = $CombatHUD/TargetTag
@onready var _outcome: Label = $CombatHUD/Outcome


func _enter_tree() -> void:
	# Establish the same beam wind before the ocean initializes its waves.
	var ocean: OceanWater = $Ocean
	var weather := WeatherManager.new()
	weather.procedural_wind_enabled = false
	weather.gusts_enabled = false
	weather.regional_wind_enabled = false
	weather.target_wind_direction_deg = 180.0
	ocean.add_child(weather)
	ocean.weather = weather
	if DisplayServer.get_name() == "headless":
		ocean.wave_mode = OceanWater.WaveMode.GERSTNER


func _ready() -> void:
	var switcher: ShipSwitcherHUD = $ShipSwitcherHUD
	switcher.switch_to(CORVETTE_INDEX)
	switcher.hide()
	switcher.process_mode = Node.PROCESS_MODE_DISABLED
	$WindDebugPanel.hide()
	player = $ShipBody
	player.set_meta(&"combat_id", PLAYER_ID)
	target.set_meta(&"combat_id", TARGET_ID)
	var beam := player.global_basis * ShipAxes.STARBOARD
	beam.y = 0.0
	target.global_transform = player.global_transform
	target.global_position += beam.normalized() * target_side * target_distance_m

	# Route keyboard input once, preserving the rig's locks and steering physics.
	player.sail_controller.set_process_unhandled_key_input(false)
	player.anchor_controller.set_process_unhandled_key_input(false)
	player.rudder_controller.set_physics_process(false)
	$NavigationHUD.set_card_mouse_filter(Control.MOUSE_FILTER_STOP)
	$BroadsideAim.setup(player, $Ocean)
	$Cannon.setup(player, $BroadsideAim)
	player_hull = combat.register(player, HullCombat.Source.PLAYER, player_max_health)
	target_hull = combat.register(target, HullCombat.Source.BOT, target_max_health)
	salvage.setup(combat, player_hull, target_hull)
	looting.setup(salvage, player.anchor_controller)
	_tag.hull = target_hull
	_tag.caption = "BRİK"
	$CombatHUD/PlayerHull.hull = player_hull
	$CombatHUD/PlayerHull.caption = "KORVET"
	$Cannon.impacted.connect(combat.apply_impact)
	combat.sunk.connect(_on_sunk)


func issue_order(ship_id: StringName, order: Order, steer := 0.0) -> bool:
	if ship_id != PLAYER_ID or not player_hull.afloat():
		return false
	match order:
		Order.OPEN_SAILS, Order.CLOSE_SAILS:
			var sails := player.sail_controller as StagedSails
			var before := sails.target_stage
			sails.step_stage(1 if order == Order.OPEN_SAILS else -1)
			return before != sails.target_stage
		Order.ANCHOR:
			return player.anchor_controller != null and player.anchor_controller.toggle()
		Order.STEER:
			player.rudder_controller.steer = clampf(steer, -1.0, 1.0)
			return true
	return false


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.is_canceled():
		return
	var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	match code:
		KEY_W: issue_order(PLAYER_ID, Order.OPEN_SAILS)
		KEY_S: issue_order(PLAYER_ID, Order.CLOSE_SAILS)
		KEY_X: issue_order(PLAYER_ID, Order.ANCHOR)
		KEY_Q: looting.cycle(-1)
		KEY_E: looting.cycle(1)
		KEY_F: looting.start()
		KEY_BACKSPACE:
			if get_tree().current_scene == self:
				get_tree().reload_current_scene.call_deferred()
		_: return
	get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if not player_hull.afloat():
		return
	var rudder := player.rudder_controller
	issue_order(PLAYER_ID, Order.STEER, RudderController.keyboard_steer() if rudder.input_enabled else 0.0)
	rudder.advance(delta)


func _process(_delta: float) -> void:
	if not player_hull.afloat() or not target_hull.afloat():
		_tag.hide()
		return
	var camera := get_viewport().get_camera_3d()
	_tag.visible = is_instance_valid(target) and camera != null and camera.is_position_in_frustum(target.global_position)
	if not _tag.visible:
		return
	var offset := target.global_position - player.global_position
	_tag.distance = roundi(Vector2(offset.x, offset.z).length())
	var mast := camera.unproject_position(_tag_anchor.global_position)
	var origin := mast - Vector2(_tag.size.x * 0.5, _tag.size.y + 8.0)
	var margin := Vector2(12, 12)
	# When the upper mast reaches the HUD, show the range below the hull instead.
	if origin.y < margin.y or Rect2(origin, _tag.size).intersects($CombatHUD/Controls.get_global_rect()):
		var below := target.global_position - camera.global_basis.y * 18.0
		origin.y = camera.unproject_position(below).y
	_tag.position = origin.clamp(margin, get_viewport().get_visible_rect().size - _tag.size - margin).round()


func _on_sunk(loss: HullCombat.Loss) -> void:
	if salvage.wrecks.has(salvage.key_for(loss)):
		return
	var wreck := salvage.from_loss(loss)
	if wreck == null:
		return
	_tag.hide()
	if loss.ship_id == PLAYER_ID:
		_stop_player()
		_outcome.text = "KORVET BATIYOR"
	elif player_hull.afloat():
		_outcome.text = "BRİK BATIYOR"
	_outcome.show()
	var sinking := Sinking.new()
	add_child(sinking)
	sinking.finished.connect(wreck.show)
	sinking.finished.connect(_on_submerged.bind(loss.ship_id))
	sinking.begin(combat.hulls[loss.ship_id].body, loss.final_hit.position, $Ocean.global_position.y)


func _stop_player() -> void:
	$BroadsideAim.cancel()
	$BroadsideAim.process_mode = Node.PROCESS_MODE_DISABLED
	$NavigationHUD.set_ship(null)
	$CombatHUD/SalvoHUD.hide()
	$CombatHUD/Controls.hide()
	player.freeze = true
	# Keep the last view when the ship and its chase camera leave the scene.
	var chase: Camera3D = player.get_node("ChaseCamera")
	var view := Camera3D.new()
	view.set_orthogonal(chase.size, chase.near, chase.far)
	add_child(view)
	view.global_transform = chase.global_transform
	view.make_current()
	$Ocean.follow_target = null


func _on_submerged(ship_id: StringName) -> void:
	if ship_id == PLAYER_ID:
		_outcome.text = "KORVET BATTI"
		if get_tree().current_scene == self:
			_outcome.text += "    ·    Backspace ile yeniden başlat"
	elif player_hull.afloat():
		_outcome.text = "BRİK BATTI"
		await get_tree().create_timer(3.0).timeout
		if player_hull.afloat():
			_outcome.hide()
