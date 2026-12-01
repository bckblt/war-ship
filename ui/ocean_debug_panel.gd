extends CanvasLayer

@export var ocean_path: NodePath = NodePath("../OceanSurface")
@export var ship_path: NodePath = NodePath("../ShipBody")
var ocean: OceanClipmap
var ship: RigidBody3D
var panel: PanelContainer
var sliders: Dictionary = {}

func _ready() -> void:
	ocean = get_node_or_null(ocean_path) as OceanClipmap
	ship = get_node_or_null(ship_path) as RigidBody3D
	_build_ui()
	visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		visible = not visible

func _build_ui() -> void:
	panel = PanelContainer.new()
	panel.position = Vector2(20, 20)
	panel.custom_minimum_size = Vector2(300, 0)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	var title := Label.new()
	title.text = "Ocean controls  [F3]"
	box.add_child(title)
	_add_slider(box, "Wind strength", "wind_strength", 0.0, 1.5, 0.01)
	_add_slider(box, "Wind direction", "wind_angle", -180.0, 180.0, 1.0)
	_add_slider(box, "Wave steepness", "steepness_scale", 0.25, 2.0, 0.01)
	_add_slider(box, "Wavelength scale", "wavelength_scale", 0.4, 2.0, 0.01)
	_add_slider(box, "Crest / shore foam", "foam_amount", 0.0, 1.0, 0.01)
	_add_buoyancy_slider(box)

func _add_slider(box: VBoxContainer, title: String, key: String, low: float, high: float, step: float) -> void:
	var row := VBoxContainer.new()
	box.add_child(row)
	var label := Label.new()
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)
	sliders[key] = {"slider": slider, "label": label, "title": title}
	if ocean and ocean.params:
		if key == "wind_angle":
			slider.value = rad_to_deg(atan2(ocean.params.wind_direction.y, ocean.params.wind_direction.x))
		else:
			slider.value = ocean.params.get(key)
	_update_label(key)
	slider.value_changed.connect(func(value: float) -> void:
		if ocean == null or ocean.params == null: return
		if key == "wind_angle":
			ocean.params.wind_direction = Vector2(cos(deg_to_rad(value)), sin(deg_to_rad(value)))
		else:
			ocean.params.set(key, value)
		_update_label(key)
		ocean.refresh_parameters()
	)

func _update_label(key: String) -> void:
	if not sliders.has(key): return
	var item: Dictionary = sliders[key]
	item.label.text = "%s: %.2f" % [item.title, item.slider.value]


func _add_buoyancy_slider(box: VBoxContainer) -> void:
	var row := VBoxContainer.new()
	box.add_child(row)
	var label := Label.new()
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 1000.0
	slider.max_value = 9000.0
	slider.step = 100.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)
	if ship:
		slider.value = ship.buoyancy_strength
	label.text = "Buoyancy strength: %.0f" % slider.value
	slider.value_changed.connect(func(value: float) -> void:
		if ship == null: return
		ship.buoyancy_strength = value
		label.text = "Buoyancy strength: %.0f" % value
	)
