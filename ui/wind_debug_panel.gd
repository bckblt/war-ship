extends CanvasLayer
## Runtime-only tools for inspecting the same weather state used by ships and FFT cascades.
const DIRECTIONS := {"N": 0.0, "NE": 45.0, "E": 90.0, "SE": 135.0, "S": 180.0, "SW": 225.0, "W": 270.0, "NW": 315.0}

@export var ocean_path := NodePath("../Ocean")
var _ocean: OceanWater
var _weather: WeatherManager
var _speed: HSlider
var _height: HSlider
var _gusts: CheckButton
var _regional: CheckButton
var _instant: CheckButton
var _readout: Label
var _mode: Label
var _elapsed := 0.0

func _ready() -> void:
	if not OS.is_debug_build():
		set_process(false)
		queue_free()
		return
	_ocean = get_node_or_null(ocean_path) as OceanWater
	if _ocean == null:
		set_process(false)
		return
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	_mode = _label(box, "")
	var presets := HBoxContainer.new()
	box.add_child(presets)
	for id in WeatherManager.PRESETS:
		_button(presets, WeatherManager.Preset.keys()[id].capitalize(), _preset.bind(id))
	_speed = _slider(box, "Wind speed (m/s)", 30.0, _speed_changed)
	_height = _slider(box, "Significant wave height (m)", 6.0, _height_changed)
	_label(box, "Wind from")
	var grid := GridContainer.new()
	grid.columns = 4
	box.add_child(grid)
	for key in DIRECTIONS:
		_button(grid, key, _select.bind(DIRECTIONS[key]))
	_gusts = _toggle(box, "Gusts", _gust_changed)
	_regional = _toggle(box, "Regional wind variation", _region_changed)
	_instant = _toggle(box, "Immediate (off = natural transition)", _transition_changed)
	_instant.set_pressed_no_signal(true)
	_readout = _label(box, "")
	_button(box, "Auto", _auto)
	_refresh()

func _label(parent: Control, caption: String) -> Label:
	var label := Label.new()
	label.text = caption
	parent.add_child(label)
	return label

func _button(parent: Control, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	parent.add_child(button)

func _toggle(parent: Control, caption: String, action: Callable) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.text = caption
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.toggled.connect(action)
	parent.add_child(toggle)
	return toggle

func _slider(parent: Control, caption: String, maximum: float, action: Callable) -> HSlider:
	_label(parent, caption)
	var slider := HSlider.new()
	slider.max_value = maximum
	slider.step = 0.1
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(action)
	parent.add_child(slider)
	return slider

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= 0.1:
		_elapsed = 0.0
		_refresh()

func _refresh() -> void:
	_weather = _ocean.weather
	if _weather == null:
		return
	_mode.text = "Weather (debug) · " + ("Manual" if _weather.manual_active else "Auto")
	_speed.set_value_no_signal(_weather.target_speed)
	_height.set_value_no_signal(_weather.target_hs)
	_gusts.set_pressed_no_signal(_weather.gusts_enabled)
	_regional.set_pressed_no_signal(_weather.regional_wind_enabled)
	_readout.text = "Wind %.1f / %.1f m/s\nHs %.2f / %.2f m  (actual / target)" % [
		_weather.wind_speed, _weather.target_speed, _ocean.get_effective_wave_height(), _weather.target_hs]

func _manual() -> bool:
	if _weather == null:
		return false
	_weather.begin_manual_debug(_instant.button_pressed)
	return true

func _preset(id: WeatherManager.Preset) -> void:
	if _manual():
		_weather.set_preset(id, _instant.button_pressed)
		_refresh()

func _speed_changed(value: float) -> void:
	if _manual():
		_weather.set_manual_targets(value, _weather.target_hs, _weather.target_wind_direction_deg)

func _height_changed(value: float) -> void:
	if _manual():
		_weather.set_manual_targets(_weather.target_speed, value, _weather.target_wind_direction_deg)

func _select(bearing: float) -> void:
	if _manual():
		var direction := rad_to_deg(WeatherManager.bearing_to_wind_angle(bearing))
		_weather.set_manual_targets(_weather.target_speed, _weather.target_hs, direction)

func _gust_changed(value: bool) -> void:
	if _manual():
		_weather.gusts_enabled = value

func _region_changed(value: bool) -> void:
	if _manual():
		_weather.regional_wind_enabled = value

func _transition_changed(_value: bool) -> void:
	if _weather != null and _weather.manual_active:
		_speed_changed(_weather.target_speed)

func _auto() -> void:
	if _weather != null:
		_weather.end_manual_debug()
		_refresh()

func _exit_tree() -> void:
	if is_instance_valid(_weather):
		_weather.end_manual_debug()
