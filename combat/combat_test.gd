extends Node3D
## Only the captain's ship accepts keyboard orders.

const StagedSails := preload("res://ocean_v2/sailing/staged_sail_controller.gd")
const HullCombat := preload("res://combat/hull_combat.gd")
const HullMeter := preload("res://combat/hull_meter.gd")
const DeckFire := preload("res://combat/deck_fire.gd")
const Sinking := preload("res://combat/sinking.gd")
const Salvage := preload("res://combat/salvage.gd")
const Looting := preload("res://combat/looting.gd")
const Repairs := preload("res://combat/repairs.gd")
const PLAYER_ID := &"player_corvette"
const TARGET_ID := &"target_brig"
const CORVETTE_INDEX := 2

enum Order { OPEN_SAILS, CLOSE_SAILS, ANCHOR, STEER, EXTINGUISH, REPAIR }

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
@onready var repairs: Repairs = $Repairs
@onready var target: StaticBody3D = $Target
var _tags: Dictionary[StringName, HullMeter] = {}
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
	player.use_external_helm()
	$NavigationHUD.set_card_mouse_filter(Control.MOUSE_FILTER_STOP)
	$BroadsideAim.setup(player, $Ocean)
	$Cannon.setup(player, $BroadsideAim)
	player_hull = combat.register(player, HullCombat.Source.PLAYER, player_max_health)
	target_hull = combat.register(target, HullCombat.Source.BOT, target_max_health)
	salvage.setup(combat, player_hull, target_hull)
	looting.setup(salvage, player.anchor_controller)
	repairs.setup(player_hull)
	_tag.hull = target_hull
	_tag.caption = "BRİK"
	_tags[TARGET_ID] = _tag
	$CombatHUD/PlayerHull.hull = player_hull
	$CombatHUD/PlayerHull.caption = "KORVET"
	$CombatHUD/Controls.text += "       [color=#7dd6c8]1 / 2 / 3[/color]  Demir / Zincir / Yangın       [color=#ffb280]G[/color]  Söndür"
	$CombatHUD/Controls.text += "       [color=#7dd6c8]R[/color]  Onar"
	$Cannon.impacted.connect(combat.apply_impact)
	combat.fire_changed.connect(_on_fire_changed)
	combat.sunk.connect(_on_sunk)


func _on_fire_changed(hull: HullCombat.Hull) -> void:
	if not is_instance_valid(hull.body):
		return
	if hull.fire != null:
		var effect := DeckFire.new()
		effect.name = "DeckFire"
		hull.body.add_child(effect)
	else:
		var effect := hull.body.get_node_or_null("DeckFire")
		if effect != null:
			hull.body.remove_child(effect)
			effect.queue_free()


func issue_order(ship_id: StringName, order: Order, steer := 0.0) -> bool:
	if ship_id != PLAYER_ID or not player_hull.afloat():
		return false
	match order:
		Order.REPAIR:
			return repairs.start()
		Order.EXTINGUISH:
			return combat.extinguish(player_hull)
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
		KEY_1: $Cannon.selected = HullCombat.Shot.Ammo.IRON
		KEY_2: $Cannon.selected = HullCombat.Shot.Ammo.CHAIN
		KEY_3: $Cannon.selected = HullCombat.Shot.Ammo.FIRE
		KEY_G: issue_order(PLAYER_ID, Order.EXTINGUISH)
		KEY_R: issue_order(PLAYER_ID, Order.REPAIR)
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


func track_bot(hull: HullCombat.Hull, title: String) -> void:
	var tag := _tag.duplicate() as HullMeter
	tag.name = "Tag_" + hull.ship_id
	tag.hull = hull
	tag.caption = title
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$CombatHUD.add_child(tag)
	_tags[hull.ship_id] = tag


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var reserved: Array[Rect2] = [$CombatHUD/Controls.get_global_rect(), $CombatHUD/CargoHUD.get_global_rect()]
	var guidance := get_node_or_null("FenerPort/Guidance/PortHUD") as Control
	if guidance != null and guidance.visible:
		reserved.append(Rect2(guidance.global_position, Vector2(guidance.size.x, 290)))
	for tag: HullMeter in _tags.values():
		var body := tag.hull.body
		tag.visible = player_hull.afloat() and tag.hull.afloat() and is_instance_valid(body) and (
			camera != null and camera.is_position_in_frustum(body.global_position))
		if not tag.visible:
			continue
		# Reserve space for rig condition before placing the tag, keeping AI intent visible.
		tag.size.x = (310.0 if tag == _tag else 350.0) + (96.0 if tag.hull.sail_condition() < 1.0 else 0.0)
		tag.size.y = 82.0 if tag.hull.fire != null else 52.0
		var offset := body.global_position - player.global_position
		tag.distance = roundi(Vector2(offset.x, offset.z).length())
		var mast := camera.unproject_position(body.get_node("TagAnchor").global_position)
		var origin := mast - Vector2(tag.size.x * 0.5, tag.size.y + 8.0)
		# Keep room at the bottom for the captain's health, cannons and navigation.
		var margin := Vector2(12, 12)
		var bounds := Vector2(get_viewport().get_visible_rect().size.x, $CombatHUD/PlayerHull.position.y)
		var below := camera.unproject_position(body.global_position - camera.global_basis.y * 18.0)
		var maximum := bounds - tag.size - margin
		var anchor := origin.clamp(margin, maximum)
		var positions := [anchor, Vector2(anchor.x, below.y)]
		for area in reserved:
			if area.intersects(Rect2(anchor, tag.size)):
				positions.append(Vector2(area.end.x + 8, anchor.y))
				positions.append(Vector2(area.position.x - tag.size.x - 8, anchor.y))
		# Prefer the nearest unobstructed position, leaving the other ships readable.
		var best := INF
		for point: Vector2 in positions:
			var candidate := point.clamp(margin, maximum).round()
			var rect := Rect2(candidate, tag.size)
			var score := anchor.distance_squared_to(candidate)
			for area in reserved:
				if rect.intersects(area):
					score += 1000000.0
			if score < best:
				best = score
				tag.position = candidate
		reserved.append(tag.get_global_rect().grow(8.0))


func _on_sunk(loss: HullCombat.Loss) -> void:
	if salvage.wrecks.has(salvage.key_for(loss)):
		return
	var wreck := salvage.from_loss(loss)
	if wreck == null:
		return
	if _tags.has(loss.ship_id):
		_tags[loss.ship_id].hide()
	if loss.ship_id == PLAYER_ID:
		_stop_player()
		_outcome.text = "KORVET BATIYOR"
	elif player_hull.afloat():
		_outcome.text = _tags[loss.ship_id].caption + " BATIYOR"
	_outcome.show()
	var sinking := Sinking.new()
	add_child(sinking)
	sinking.finished.connect(wreck.show)
	sinking.finished.connect(_on_submerged.bind(loss.ship_id))
	var body := combat.hulls[loss.ship_id].body
	if body is RigidBody3D:
		body.freeze = true
	sinking.begin(body, loss.final_hit.position, $Ocean.global_position.y)


func _stop_player() -> void:
	repairs.close()
	$BroadsideAim.cancel()
	$BroadsideAim.process_mode = Node.PROCESS_MODE_DISABLED
	$NavigationHUD.set_ship(null)
	$CombatHUD/SalvoHUD.hide()
	$CombatHUD/Controls.hide()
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
		_outcome.text = _tags[ship_id].caption + " BATTI"
		await get_tree().create_timer(3.0).timeout
		if player_hull.afloat():
			_outcome.hide()
