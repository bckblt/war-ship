class_name ShipSwitcherHUD
extends CanvasLayer
## Top-center instant ship switcher for the 5 WarShip Tiers (+ legacy Pinnace).
## Uses each ship's staged sails on the main ocean and in the Ocean V2 preview.

const StagedSailScript = preload("res://ocean_v2/sailing/staged_sail_controller.gd")
const ApparentWindAnimatorScript = preload("res://ocean_v2/sailing/apparent_wind_sail_animator.gd")
const ApparentWindScript = preload("res://ocean_v2/sailing/sail_apparent_wind.gd")
const SailAeroScript = preload("res://ocean_v2/sailing/sail_aerodynamics.gd")
const AutoTrimScript = preload("res://ocean_v2/sailing/automatic_sail_trim.gd")

const SHIPS := [
	{
		"id": "tier1_schooner",
		"short": "T1 Uskuna",
		"title": "Tier 1 · Naval Schooner (Uskuna)",
		"specs": "Boy 22.0m (LOA 28.5m) · En 6.2m · 140t · 2 Direk · 4 Yelken (410 m²) · 6 Top",
		"scene": "res://ship/tiers/Tier1Schooner.tscn",
		"key": KEY_F1,
		"stages": [
			["sail_main_1", "sail_fore_1"],
			["sail_jib_1", "sail_jib_2"],
		],
	},
	{
		"id": "tier2_brig",
		"short": "T2 Brik",
		"title": "Tier 2 · Brig (Brik)",
		"specs": "Boy 28.5m (LOA 36.5m) · En 8.0m · 320t · 2 Direk · 8 Yelken (815 m²) · 12 Top",
		"scene": "res://ship/tiers/Tier2Brig.tscn",
		"key": KEY_F2,
		"stages": [
			["sail_main_2", "sail_fore_2"],
			["sail_main_1", "sail_fore_1"],
			["sail_main_spanker", "sail_jib_1"],
			["sail_main_3", "sail_fore_3"],
		],
	},
	{
		"id": "tier3_corvette",
		"short": "T3 Korvet",
		"title": "Tier 3 · Corvette (Korvet)",
		"specs": "Boy 35.5m (LOA 46.0m) · En 9.6m · 500t · 3 Direk · 11 Yelken (1.245 m²) · 24 Top",
		"scene": "res://ship/tiers/Tier3Corvette.tscn",
		"key": KEY_F3,
		"stages": [
			["sail_main_2", "sail_fore_2", "sail_mizzen_1"],
			["sail_main_1", "sail_fore_1"],
			["sail_mizzen_spanker", "sail_jib_1", "sail_jib_2"],
			["sail_main_3", "sail_fore_3", "sail_mizzen_2"],
		],
	},
	{
		"id": "tier4_frigate",
		"short": "T4 Firkateyn",
		"title": "Tier 4 · Frigate (Firkateyn)",
		"specs": "Boy 46.0m (LOA 58.0m) · En 12.2m · 1.200t · 3 Direk · 15 Yelken (2.185 m²) · 32 Top (2 Kat)",
		"scene": "res://ship/tiers/Tier4Frigate.tscn",
		"key": KEY_F4,
		"stages": [
			["sail_main_2", "sail_fore_2", "sail_mizzen_1"],
			["sail_main_1", "sail_fore_1"],
			["sail_mizzen_spanker", "sail_jib_1", "sail_jib_2", "sail_jib_3"],
			["sail_main_3", "sail_fore_3", "sail_mizzen_2", "sail_main_4", "sail_fore_4", "sail_mizzen_3"],
		],
	},
	{
		"id": "tier5_ship_of_the_line",
		"short": "T5 Hat Gemisi",
		"title": "Tier 5 · Ship of the Line (Hat Gemisi · Flagship)",
		"specs": "Boy 60.0m (LOA 74.5m) · En 16.2m · 2.600t · 3 Direk · 16 Yelken (3.465 m²) · 56 Top (3 Kat)",
		"scene": "res://ship/tiers/Tier5ShipOfTheLine.tscn",
		"key": KEY_F5,
		"stages": [
			["sail_main_2", "sail_fore_2", "sail_mizzen_1"],
			["sail_main_1", "sail_fore_1"],
			["sail_mizzen_spanker", "sail_jib_1", "sail_jib_2", "sail_jib_3", "sail_jib_4"],
			["sail_main_3", "sail_fore_3", "sail_mizzen_2", "sail_main_4", "sail_fore_4", "sail_mizzen_3"],
		],
	},
	{
		"id": "pinnace_legacy",
		"short": "Pinnace",
		"title": "Legacy · Pirate Pinnace (Orijinal Tier 3)",
		"specs": "Boy 33.2m · En 9.1m · 389t · 3 Direk · 10 Yelken (330 m²)",
		"scene": "res://ship/PinnaceTemplate.tscn",
		"key": KEY_F6,
		"stages": [
			["fore_topsail", "main_topsail", "mizzen_topsail"],
			["fore_course", "main_course", "mizzen_course"],
			["spritsail"],
			["fore_topgallant", "main_topgallant", "mizzen_topgallant"],
		],
	},
]

const BG_COLOR := Color("#11232de8")
const BTN_IDLE := Color("#1b3544e8")
const BTN_HOVER := Color("#264a5ef0")
const BTN_ACTIVE := Color("#235b59f5")
const BORDER_ACTIVE := Color("#efc479")
const BORDER_IDLE := Color("#436a7a88")
const TEXT_IVORY := Color("#eee9d8")
const TEXT_GOLD := Color("#efc479")
const TEXT_TEAL := Color("#7dd6c8")

var active_index := -1
var _buttons: Array[Button] = []
var _info_label: Label
var _scenes: Dictionary = {}


func _ready() -> void:
	layer = 10
	_build_ui()
	_detect_initial_ship()


func _build_ui() -> void:
	var anchor := Control.new()
	anchor.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(anchor)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	center.offset_top = 12
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor.add_child(center)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = BG_COLOR
	style.border_color = BORDER_IDLE
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	panel.add_child(vbox)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	vbox.add_child(row)

	for i in SHIPS.size():
		var info: Dictionary = SHIPS[i]
		var btn := Button.new()
		btn.text = "[F%d] %s" % [i + 1, info["short"]]
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_size_override("font_size", 14)
		btn.pressed.connect(switch_to.bind(i))
		row.add_child(btn)
		_buttons.append(btn)

	_info_label = Label.new()
	_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info_label.add_theme_font_size_override("font_size", 12)
	_info_label.add_theme_color_override("font_color", TEXT_TEAL)
	vbox.add_child(_info_label)

	_refresh_buttons()


func _make_btn_style(bg: Color, border: Color, border_w: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(5)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	return s


func _refresh_buttons() -> void:
	for i in _buttons.size():
		var btn := _buttons[i]
		var is_active := i == active_index
		var normal := _make_btn_style(BTN_ACTIVE if is_active else BTN_IDLE, BORDER_ACTIVE if is_active else BORDER_IDLE, 2 if is_active else 1)
		var hover := _make_btn_style(BTN_ACTIVE if is_active else BTN_HOVER, BORDER_ACTIVE if is_active else TEXT_TEAL, 2 if is_active else 1)
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", hover)
		btn.add_theme_color_override("font_color", TEXT_GOLD if is_active else TEXT_IVORY)
		btn.add_theme_color_override("font_hover_color", TEXT_GOLD if is_active else Color.WHITE)
	if active_index >= 0 and active_index < SHIPS.size():
		var info: Dictionary = SHIPS[active_index]
		_info_label.text = "%s  —  %s" % [info["title"], info["specs"]]
	else:
		_info_label.text = "Gemi seçmek için üstteki butonlara tıkla veya F1–F6 tuşlarını kullan"


func _detect_initial_ship() -> void:
	var ship := _current_ship()
	if ship == null:
		return
	var scene_path := ship.scene_file_path
	for i in SHIPS.size():
		if SHIPS[i]["scene"] == scene_path:
			active_index = i
			break
	if active_index < 0:
		active_index = SHIPS.size() - 1
	_refresh_buttons()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	for i in SHIPS.size():
		if code == SHIPS[i]["key"]:
			switch_to(i)
			get_viewport().set_input_as_handled()
			return


func _current_ship() -> BaseShip:
	var root_node := get_parent()
	if root_node == null:
		return null
	var direct := root_node.get_node_or_null("ShipBody") as BaseShip
	if direct != null:
		return direct
	for child in root_node.get_children():
		if child is BaseShip:
			return child as BaseShip
	return null


func _load_ship_scene(index: int) -> PackedScene:
	if not _scenes.has(index):
		_scenes[index] = load(SHIPS[index]["scene"]) as PackedScene
	return _scenes[index] as PackedScene


func switch_to(index: int) -> void:
	if index < 0 or index >= SHIPS.size():
		return
	if index == active_index and _current_ship() != null:
		return
	var parent := get_parent()
	if parent == null:
		return
	var packed := _load_ship_scene(index)
	if packed == null:
		push_error("ShipSwitcherHUD: failed to load %s" % SHIPS[index]["scene"])
		return

	var old_ship := _current_ship()
	var weather_ctrl := parent.get_node_or_null("WeatherController") as WeatherController
	var ocean := parent.get_node_or_null("Ocean") as OceanWater
	var clipmap := parent.get_node_or_null("Clipmap") as OceanV2Clipmap
	var nav_hud := parent.get_node_or_null("NavigationHUD") as NavigationHUD

	# Preserve horizontal position, heading (yaw), and horizontal velocity smoothly
	var spawn_x := 0.0
	var spawn_z := 0.0
	var spawn_yaw := 0.0
	var horiz_vel := Vector3.ZERO
	if old_ship != null:
		spawn_x = old_ship.global_position.x
		spawn_z = old_ship.global_position.z
		var fwd := old_ship.global_transform.basis * ShipAxes.FORWARD
		fwd.y = 0.0
		if fwd.length_squared() > 1e-6:
			fwd = fwd.normalized()
			spawn_yaw = atan2(fwd.x, fwd.z)
		horiz_vel = Vector3(old_ship.linear_velocity.x, 0.0, old_ship.linear_velocity.z)
		# Remove immediately so old hull mask / ShipBody name / camera do not conflict
		parent.remove_child(old_ship)
		old_ship.queue_free()

	# Place ship-local waterline (Y = +1.0 m) right at mean sea level
	var sea_y := ocean.global_position.y if ocean != null else 0.0
	var spawn_y := sea_y - 1.0

	var new_ship := packed.instantiate() as BaseShip
	new_ship.name = "ShipBody"
	new_ship.transform = Transform3D(Basis(Vector3.UP, spawn_yaw), Vector3(spawn_x, spawn_y, spawn_z))

	configure_sailing(new_ship, index, weather_ctrl)

	parent.add_child(new_ship)
	new_ship.linear_velocity = horiz_vel
	new_ship.angular_velocity = Vector3.ZERO

	# Rebind ocean follow target & sea spray
	if ocean != null:
		ocean.follow_target = new_ship
	if clipmap != null:
		clipmap.follow_target = new_ship

	# Activate the new ship's calibrated orthographic ChaseCamera
	var cam := new_ship.get_node_or_null("ChaseCamera") as Camera3D
	if cam != null:
		cam.current = true

	# Rebind NavigationHUD if present (main.tscn)
	if nav_hud != null:
		nav_hud.set_ship(new_ship)

	active_index = index
	_refresh_buttons()


# Also used by non-player ships before entering the tree. Never rebind the view.
static func configure_sailing(ship: BaseShip, index: int, weather_ctrl: WeatherController = null) -> void:
	if weather_ctrl != null:
		ship.ocean_provider = weather_ctrl
		ship.sailing_controls_enabled = false
		ship.wake_enabled = false
	else:
		ship.ocean_path = NodePath("../Ocean")
		ship.sailing_controls_enabled = true
		ship.wake_enabled = true
		ship.sail_configs = null
		ship.wind_alignment_enabled = false
	var raw_stages: Array = SHIPS[index]["stages"]
	var stages: Array[PackedStringArray] = []
	for grp in raw_stages:
		var packed_grp := PackedStringArray()
		for sid in grp:
			packed_grp.append(String(sid))
		stages.append(packed_grp)

	var apparent_wind := Node.new()
	apparent_wind.name = "ApparentWind"
	apparent_wind.process_physics_priority = 1
	apparent_wind.set_script(ApparentWindScript)
	ship.add_child(apparent_wind)

	var sail_ctrl := Node.new()
	sail_ctrl.name = "SailController"
	sail_ctrl.set_script(StagedSailScript)
	sail_ctrl.set("stages", stages)

	var sail_anim := Node.new()
	sail_anim.name = "SailAnimator"
	sail_anim.set_script(ApparentWindAnimatorScript)
	sail_anim.set("apparent_wind", apparent_wind)
	sail_ctrl.add_child(sail_anim)
	ship.add_child(sail_ctrl)

	var aero := SailAeroScript.new()
	aero.name = "SailAerodynamics"
	aero.process_physics_priority = 2
	aero.set("apparent_wind", apparent_wind)
	ship.add_child(aero)

	var trim := Node.new()
	trim.name = "AutomaticTrim"
	trim.process_physics_priority = 3
	trim.set_script(AutoTrimScript)
	trim.set("sails", sail_ctrl)
	trim.set("apparent_wind", apparent_wind)
	ship.add_child(trim)
