extends Control
## Passive, resolution-independent instrument. Bearings rotate clockwise on screen.
enum Kind { SAIL, COMPASS, HELM }
const IVORY := Color("#eee9d8")
const TEAL := Color("#7dd6c8")
const GOLD := Color("#efc479")
var kind := Kind.SAIL
var key := 0
var furled := false
var angle := 0.0
var selected := false
var pending := false

func _draw() -> void:
	var center := size * 0.5
	match kind:
		Kind.SAIL:
			var ink := GOLD if pending else (TEAL if selected else IVORY)
			if selected or pending:
				draw_style_box(get_theme_stylebox("focus", "Button"), Rect2(Vector2.ONE, size - Vector2.ONE * 2.0))
			var mast := Vector2(center.x, 14)
			draw_line(mast + Vector2.UP * 10, mast + Vector2.DOWN * 10, ink, 1.5, true)
			var yard := Vector2.RIGHT.rotated(angle) * 12
			if furled:
				draw_line(mast - yard, mast + yard, ink, 3, true)
			else:
				var belly := yard.orthogonal().normalized() * 6
				draw_colored_polygon(PackedVector2Array([mast-yard, mast+yard, mast+yard*.6+belly, mast-yard*.6+belly]), ink)
			draw_string(ThemeDB.fallback_font, Vector2(0, size.y-3), str(key), HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, ink)
		Kind.COMPASS:
			draw_arc(center, 15, 0, TAU, 40, IVORY, 1.3, true)
			draw_line(center + Vector2.UP*15, center + Vector2.UP*20, GOLD, 2, true)
			var tip := Vector2.UP.rotated(angle)
			draw_colored_polygon(PackedVector2Array([center+tip*13, center+tip.orthogonal()*4, center-tip*4, center-tip.orthogonal()*4]), TEAL)
		Kind.HELM:
			draw_arc(center, 13, 0, TAU, 36, IVORY, 2, true)
			for i in 8:
				var arm := Vector2.UP.rotated(angle + TAU*i/8.0)
				draw_line(center, center+arm*18, GOLD if i==0 else IVORY, 2, true)
			draw_circle(center, 3.5, TEAL)
