extends Control

const GOLD := Color("#f5c679")
const MINT := Color("#83e1cd")
const INK := Color("#081c27")
const WHITE := Color("#f4f3e9")
const MUTED := Color("#a0bdc6")
const EDGE := Color("#284550")
const ALERT := Color("#ff9978")


func _button(id: String, caption: String, area: Rect2, action: Callable, primary := false) -> void:
	var b := Button.new()
	b.name = id
	b.position = area.position
	b.size = area.size
	b.text = caption
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 24 if area.size.x > 60 else 30)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(6)
		style.bg_color = GOLD if primary else Color("#203f4c")
		if state == "hover":
			style.bg_color = style.bg_color.lightened(0.22)
		elif state == "pressed":
			style.bg_color = style.bg_color.darkened(0.22)
		elif state == "disabled":
			style.bg_color = Color("#18313b")
		b.add_theme_stylebox_override(state, style)
		var color := INK if primary else WHITE
		var key := "font_color" if state == "normal" else "font_%s_color" % state
		b.add_theme_color_override(key, Color("#64828b") if state == "disabled" else color)
	b.pressed.connect(action)
	add_child(b)


func _text(x: float, y: float, caption: String, px: int, color: Color, width := -1.0) -> void:
	var align := HORIZONTAL_ALIGNMENT_CENTER if width > 0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(get_theme_default_font(), Vector2(x, y), caption, align, width, px, color)
