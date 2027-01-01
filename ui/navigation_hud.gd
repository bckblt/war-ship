class_name NavigationHUD
extends CanvasLayer

const Instrument = preload("res://ui/sailing_instrument.gd")
const StagedSailController := preload("res://ocean_v2/sailing/staged_sail_controller.gd")
const MS_TO_KNOTS := 1.0 / 0.514444
const CARDINALS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const ANCHOR_STATES := ["Stowed", "Releasing", "Descending", "Holding", "Retrieving", "Lost"]

@export var ship_path := NodePath("../ShipBody")
@export var ocean_path := NodePath("../Ocean")
@export var sail_guidance := false ## Opt-in developer guidance, debug builds only.
var ship: BaseShip
var weather: WeatherManager
var _sails: SailController
var _anchor: AnchorController
var _icons: Array[Instrument] = []
var _compass: Instrument
var _helm: Instrument
var _navigation: Label
var _wind: Label
var _rudder: Label
var _anchor_state: Label
var _sail_state: Label
var _sail_bar: ProgressBar
var _anchor_bar: ProgressBar
var _debug: Label
var _root_flow: HFlowContainer
var _elapsed := 0.0

func _ready() -> void:
	var initial := get_node_or_null(ship_path) as BaseShip
	if initial != null:
		set_ship(initial)

func set_ship(new_ship: BaseShip) -> void:
	if _sails != null and is_instance_valid(_sails):
		if _sails.transition_started.is_connected(_sail_changed.unbind(1)):
			_sails.transition_started.disconnect(_sail_changed.unbind(1))
		if _sails.transition_finished.is_connected(_sail_changed):
			_sails.transition_finished.disconnect(_sail_changed)
	if _anchor != null and is_instance_valid(_anchor):
		if _anchor.state_changed.is_connected(_anchor_changed):
			_anchor.state_changed.disconnect(_anchor_changed)
	if _root_flow != null and is_instance_valid(_root_flow):
		_root_flow.queue_free()
		_root_flow = null
	_icons.clear()
	_compass = null
	_helm = null
	_navigation = null
	_wind = null
	_rudder = null
	_anchor_state = null
	_sail_state = null
	_sail_bar = null
	_anchor_bar = null
	_debug = null
	ship = new_ship
	if ship == null:
		return
	_sails = ship.sail_controller
	_anchor = ship.anchor_controller
	var flow := HFlowContainer.new()
	_root_flow = flow
	add_child(flow)
	flow.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	flow.offset_left = 12
	flow.offset_right = -12
	flow.offset_bottom = -12
	flow.offset_top = -12
	flow.grow_vertical = Control.GROW_DIRECTION_BEGIN
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 4)
	if _sails is StagedSailController or (_sails != null and _sails.config_set != null):
		var box := _card(flow)
		if _sails.config_set != null:
			_add_config_icons(box)
		_sail_state = _label(box)
		_sail_bar = _bar(box)
		_sails.transition_started.connect(_sail_changed.unbind(1))
		_sails.transition_finished.connect(_sail_changed)
		_sail_changed()
	var nav := HBoxContainer.new()
	_card(flow).add_child(nav)
	_compass = _instrument(nav, Instrument.Kind.COMPASS, Vector2(40,44))
	_navigation = _label(nav)
	_wind = _label(_card(flow))
	var helm_row := HBoxContainer.new()
	_card(flow).add_child(helm_row)
	_helm = _instrument(helm_row, Instrument.Kind.HELM, Vector2(40,44))
	_rudder = _label(helm_row)
	if _anchor != null:
		var box := _card(flow)
		_anchor_state = _label(box)
		_anchor_bar = _bar(box)
		_anchor.state_changed.connect(_anchor_changed)
		_anchor_changed(_anchor.state)
	if OS.is_debug_build() and sail_guidance:
		_debug = _label(_card(flow))
	_ignore_mouse(flow)
	_read_instruments()

func set_card_mouse_filter(filter: Control.MouseFilter) -> void:
	# Keep gaps in the flow transparent to gameplay input.
	for panel in _root_flow.get_children():
		panel.mouse_filter = filter

func _ignore_mouse(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in c.get_children():
		_ignore_mouse(child)

func _card(parent: Control) -> VBoxContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#11232de8")
	style.set_corner_radius_all(5)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		style.set_content_margin(side, 8)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	return box

func _label(parent: Control) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 16)
	parent.add_child(label)
	return label

func _instrument(parent: Control, kind: Instrument.Kind, minimum: Vector2) -> Instrument:
	var icon := Instrument.new()
	icon.kind = kind
	icon.custom_minimum_size = minimum
	parent.add_child(icon)
	return icon

func _bar(parent: Control) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(80, 5)
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.001
	parent.add_child(bar)
	return bar

func _add_config_icons(box: Control) -> void:
	var row := HBoxContainer.new()
	box.add_child(row)
	for key in range(1, 7):
		var config := _sails.config_set.get_config(key)
		if config == null:
			continue
		var icon := _instrument(row, Instrument.Kind.SAIL, Vector2(34, 44))
		icon.key = key
		icon.furled = not config.deployed.has(1)
		for i in config.deployed.size():
			if config.deployed[i] != 0:
				icon.angle = -config.angle_rad(config.sail_ids[i])
				break
		_icons.append(icon)

func _sail_changed(_key := 0) -> void:
	var staged := _sails as StagedSailController
	if staged != null:
		_sail_state.text = "Sails [W/S] · Target stage %d/%d" % [staged.target_stage, staged.stages.size()]
	else:
		var active := _sails.config_set.get_config(_sails.current_key)
		var target := _sails.config_set.get_config(_sails.target_key)
		_sail_state.text = ("%s → %s" % [active.label, target.label]) if _sails.transitioning else active.label
	if (staged == null and _sails.transitioning) or (_anchor != null and _anchor.sails_locked()):
		_sail_state.text += " · Locked"
	for icon in _icons:
		icon.selected = icon.key == _sails.current_key
		icon.pending = _sails.transitioning and icon.key == _sails.target_key
		icon.queue_redraw()
	_sail_bar.visible = _sails.transitioning
	_sail_bar.value = _sails.progress

func _anchor_changed(state: int) -> void:
	_anchor_state.text = "Çapa kayıp" if state == AnchorController.State.LOST else "Anchor [X] · " + ANCHOR_STATES[state]
	_anchor_bar.visible = state in [AnchorController.State.RELEASING, AnchorController.State.DESCENDING, AnchorController.State.RETRIEVING]
	_update_anchor_progress()
	if _sail_state != null:
		_sail_changed()

func _update_anchor_progress() -> void:
	var cfg := _anchor.config
	var elapsed := _anchor.state_time
	if _anchor.state == AnchorController.State.RETRIEVING:
		_anchor_bar.value = elapsed / maxf(_anchor.active_retrieval_duration, 0.01)
	else:
		if _anchor.state == AnchorController.State.DESCENDING:
			elapsed += cfg.anchor_release_time
		_anchor_bar.value = elapsed / maxf(cfg.anchor_release_time + cfg.anchor_descent_time, 0.01)

## Compass bearing (deg, [0,360)) of a world-space XZ direction.
static func compass_of(dir: Vector2) -> float:
	return fposmod(rad_to_deg(atan2(dir.x, -dir.y)), 360.0)


static func heading_of(ship_transform: Transform3D) -> float:
	var f := ship_transform.basis * ShipAxes.FORWARD
	return compass_of(Vector2(f.x, f.z))


## Bearing the wind comes FROM for a wind velocity vector.
static func wind_from_of(wind_xz: Vector2) -> float:
	return compass_of(-wind_xz)


static func cardinal(deg: float) -> String:
	return CARDINALS[int(roundf(deg / 45.0)) % 8]



func _process(delta: float) -> void:
	if ship == null or not is_instance_valid(ship):
		return
	if _sails != null and _sail_bar != null and _sails.transitioning:
		_sail_bar.value = _sails.progress
	if _anchor != null and _anchor_bar != null and _anchor_bar.visible:
		_update_anchor_progress()
	if ship.rudder_controller != null and _helm != null:
		var wheel := ship.rudder_controller.angle_rad() * 4.0
		if not is_equal_approx(wheel, _helm.angle):
			_helm.angle = wheel
			_helm.queue_redraw()
	_elapsed += delta
	if _elapsed >= 0.1:
		_elapsed = fmod(_elapsed, 0.1)
		_read_instruments()

func _read_instruments() -> void:
	var heading := heading_of(ship.global_transform)
	var v := ship.linear_velocity
	_compass.angle = deg_to_rad(heading)
	_compass.queue_redraw()
	_navigation.text = "HDG %03d° %s\n%.1f kn" % [roundi(heading) % 360, cardinal(heading), Vector2(v.x, v.z).length() * MS_TO_KNOTS]
	if ship.rudder_controller != null:
		_rudder.text = "Rudder\n%+.1f°" % ship.rudder_controller.angle_deg
	if weather == null:
		var ocean := get_node_or_null(ocean_path) as OceanWater
		if ocean != null:
			weather = ocean.weather
	if weather == null:
		_wind.text = "True wind unavailable"
		return
	var wind := weather.get_wind_velocity(Vector2(ship.global_position.x, ship.global_position.z))
	if wind.is_zero_approx():
		_wind.text = "True wind · Calm"
	else:
		var source := wind_from_of(wind)
		var rel := wrapf(source - heading, -180.0, 180.0)
		var relative := "Ahead" if absf(rel) < 0.5 else ("Astern" if absf(rel) > 179.5 else "%d° %s" % [roundi(absf(rel)), "STBD" if rel > 0 else "PORT"])
		_wind.text = "Wind from %03d° %s\n%.1f kn · %s" % [roundi(source) % 360, cardinal(source), wind.length() * MS_TO_KNOTS, relative]
	if _debug != null:
		_debug.text = guidance_text()

## Debug sail guidance from SailEfficiency (no sail switching). Returns "" when the ship has no sail model.
func guidance_text() -> String:
	var eff: SailEfficiency = ship.get("sail_efficiency")
	var sc = ship.get("sail_controller")
	var pc: ShipPhysicsConfig = ship.get("physics_config")
	if eff == null or sc == null or pc == null:
		return ""
	var wind := weather.get_wind_velocity(Vector2(ship.global_position.x, ship.global_position.z))
	if wind.length() < pc.min_breeze:
		wind = (wind.normalized() if wind.length() > 0.0001 else Vector2.RIGHT) * pc.min_breeze
	var xf := ship.global_transform
	var best := eff.best_config(wind, xf)
	var now := eff.drive_of(eff.evaluate(wind, xf, sc.angles, sc.deployment))
	var text := "DEBUG · REC %d   EFF %d%%   OPT %d%%" % [int(best.x), roundi(now * 100.0), roundi(best.y * 100.0)]
	if best.y < pc.guidance_min_drive:
		text += "\nCOAST — NO FORWARD THRUST"
		var rc = ship.get("rudder_controller")
		var turn := 0.0
		if rc != null and absf(rc.angle_deg) > 1.0:
			turn = -signf(rc.angle_deg) # port (A) rudder turns the bow to port = +1
		elif absf(ship.angular_velocity.y) > 0.005:
			turn = signf(ship.angular_velocity.y)
		var options: Array[Vector4] = []
		for sgn in ([turn] if turn != 0.0 else [1.0, -1.0]):
			var n := eff.next_viable(wind, xf, sgn, pc.guidance_min_drive)
			if n.y >= 0.0:
				options.append(Vector4(n.x, n.y, sgn, n.z))
		options.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.y < b.y)
		if not options.is_empty():
			var o := options[0]
			text += "\nNEXT: key %d in %d° %s" % [int(o.x), roundi(o.y), "PORT" if o.z > 0.0 else "STBD"]
	return text
