extends Node3D
## Reuse the main scene's F3 rig. Only the corvette accepts sailing orders.

const StagedSails := preload("res://ocean_v2/sailing/staged_sail_controller.gd")
const PLAYER_ID := &"player_corvette"
const TARGET_ID := &"target_brig"
const CORVETTE_INDEX := 2

enum Order { OPEN_SAILS, CLOSE_SAILS, ANCHOR, STEER }

@export_enum("İskele:-1", "Sancak:1") var target_side := 1
## Horizontal distance between hull origins at spawn.
@export_range(15.0, 250.0, 1.0, "or_greater", "suffix:m") var target_distance_m := 42.0

var player: BaseShip
@onready var target: StaticBody3D = $Target
@onready var _tag_anchor: Marker3D = $Target/TagAnchor
@onready var _tag: Label = $CombatHUD/TargetTag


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


func issue_order(ship_id: StringName, order: Order, steer := 0.0) -> bool:
	if ship_id != PLAYER_ID:
		return false
	match order:
		Order.OPEN_SAILS, Order.CLOSE_SAILS:
			var sails := player.sail_controller as StagedSails
			var before := sails.target_stage
			sails.step_stage(1 if order == Order.OPEN_SAILS else -1)
			return before != sails.target_stage
		Order.ANCHOR:
			return player.anchor_controller.toggle()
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
		KEY_BACKSPACE: get_tree().reload_current_scene.call_deferred()
		_: return
	get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	var rudder := player.rudder_controller
	issue_order(PLAYER_ID, Order.STEER, RudderController.keyboard_steer() if rudder.input_enabled else 0.0)
	rudder.advance(delta)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	_tag.visible = is_instance_valid(target) and camera != null and camera.is_position_in_frustum(target.global_position)
	if not _tag.visible:
		return
	var offset := target.global_position - player.global_position
	_tag.text = "BRİK    ·    %d m" % roundi(Vector2(offset.x, offset.z).length())
	var mast := camera.unproject_position(_tag_anchor.global_position)
	var origin := mast - Vector2(_tag.size.x * 0.5, _tag.size.y + 8.0)
	var margin := Vector2(12, 12)
	# When the upper mast reaches the HUD, show the range below the hull instead.
	if origin.y < margin.y or Rect2(origin, _tag.size).intersects($CombatHUD/Controls.get_global_rect()):
		var below := target.global_position - camera.global_basis.y * 18.0
		origin.y = camera.unproject_position(below).y
	_tag.position = origin.clamp(margin, get_viewport().get_visible_rect().size - _tag.size - margin).round()
