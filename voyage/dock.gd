extends Control

const Manifest := preload("res://voyage/manifest.gd")
const GOLD := Color("#f5c679")
const MINT := Color("#83e1cd")
const INK := Color("#081c27")
const WHITE := Color("#f4f3e9")
const MUTED := Color("#a0bdc6")
const EDGE := Color("#284550")
const ALERT := Color("#ff9978")
const ITEMS := {&"iron": "Demir gülle", &"salt": "Tuz", &"tea": "Çay"}
const TIPS := {&"iron": "12’li takım", &"salt": "Sandık başına 1 yer", &"tea": "Sandık başına 2 yer"}

signal depart
var plan: Manifest
var message := ""


func setup(manifest: Manifest) -> void:
	plan = manifest
	var camera: Camera3D = $Preview/Stage/Camera
	camera.position = Vector3(-65, 38, -38)
	camera.look_at(Vector3(-1, 13, 1.5))
	var row := 0
	for kind in ITEMS:
		var y := 343 + row * 108
		_button(kind + "_less", "−", Rect2(1510, y, 54, 54), _change.bind(kind, -1))
		_button(kind + "_more", "+", Rect2(1696, y, 54, 54), _change.bind(kind, 1))
		row += 1
	if not plan.anchor_owned:
		_button("Repair", "Çapayı yenile", Rect2(718, 893, 258, 64), _repair)
	_button("Cancel", "İptal", Rect2(1094, 860, 210, 76), _cancel)
	_button("Launch", "Denize açıl    →", Rect2(1324, 860, 426, 76), depart.emit, true)
	refresh()


func _change(kind: StringName, step: int) -> void:
	plan.adjust(kind, step)
	refresh()


func _repair() -> void:
	if plan.repair_anchor():
		$Repair.hide()
		refresh("Yeni çapa takıldı.")


func _cancel() -> void:
	plan.cancel()
	refresh("Seçimler temizlendi. Depodaki yükün korunuyor.")


func refresh(note := "") -> void:
	message = note
	for kind in ITEMS:
		get_node(kind + "_less").disabled = plan.draft[kind] == 0
		get_node(kind + "_more").disabled = plan.draft[kind] >= plan.stock[kind] or (
			kind == &"iron" and plan.draft.iron >= Manifest.MAGAZINE)
	$Launch.disabled = not plan.problem().is_empty()
	queue_redraw()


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


func _draw() -> void:
	if plan == null:
		return
	_chart()
	if not plan.anchor_owned:
		_text(718, 867, "ÇAPA KAYIP", 18, ALERT)
	_text(106, 100, "BLACK  TIDE", 38, GOLD)
	_text(1044, 94, "SEFER MODU", 18, MUTED)
	draw_rect(Rect2(1212, 57, 244, 57), Color("#153f43"))
	draw_circle(Vector2(1243, 85), 6, MINT)
	_text(1262, 93, "PvE    /    Botlar", 22, MINT)
	_text(1510, 93, "PvPvE    /    Kilitli", 22, MUTED)
	draw_line(Vector2(106, 141), Vector2(1814, 141), EDGE, 2)
	_text(106, 861, "SEÇİLİ GEMİ     /     F3", 18, GOLD)
	_text(104, 927, "Korvet", 58, WHITE)
	_text(108, 975, "24 top     ·     240 gövde     ·     3 direk", 23, MUTED)
	draw_rect(Rect2(1044, 185, 756, 805), Color("#102934"))
	draw_rect(Rect2(1044, 185, 756, 3), GOLD)
	_text(1094, 254, "İskele", 44, WHITE)
	_text(1094, 301, "GÜVENLİ DEPO", 18, MUTED)
	_text(1365, 301, "STOK", 18, MUTED, 116)
	_text(1510, 301, "GEMİYE AYRILAN", 18, GOLD, 240)
	var y := 370
	for kind in ITEMS:
		draw_line(Vector2(1094, y - 51), Vector2(1750, y - 51), EDGE, 1)
		_icon(kind, Vector2(1120, y))
		_text(1169, y - 2, ITEMS[kind], 24, WHITE)
		_text(1169, y + 26, TIPS[kind], 17, MUTED)
		_text(1365, y + 8, str(plan.stock[kind]), 24, MUTED, 116)
		_text(1564, y + 10, str(plan.draft[kind]), 28, GOLD if plan.draft[kind] else MUTED, 132)
		y += 108
	draw_line(Vector2(1094, 643), Vector2(1750, 643), EDGE, 1)
	_gauge(1094, "Ambar", plan.used(), plan.capacity, "yer")
	_gauge(1440, "Cephanelik", plan.draft.iron, Manifest.MAGAZINE, "gülle")
	var error := plan.problem()
	var hint := message if message else "Bu seferde Korvet ve seçtiğin yük risk altında."
	_text(1094, 811, error if error else hint, 21, ALERT if error else MUTED)


func _gauge(x: float, label: String, used: int, total: int, unit: String) -> void:
	var tint := MINT if used <= total else ALERT
	_text(x, 698, label, 22, WHITE)
	_text(x + 199, 698, "%d / %d" % [used, total], 21, tint, 110)
	draw_rect(Rect2(x, 716, 310, 8), EDGE)
	draw_rect(Rect2(x, 716, 310.0 * minf(1.0, float(used) / total), 8), tint)
	var count := total if unit == "yer" else int(total / 12.0)
	for i in range(1, count):
		draw_rect(Rect2(x + i * 310.0 / count, 716, 4, 8), INK)
	_text(x, 757, "Boş kapasite   ·   %d %s" % [maxi(0, total - used), unit], 18, MUTED)


func _chart() -> void:
	var center := Vector2(532, 494)
	for i in 44:
		draw_circle(center, 506 - 10 * i, Color(0.14, 0.46, 0.51, 0.015))
	for i in 13:
		var x := (i - 6) * 57
		var half := sqrt(350 * 350 - x * x)
		var grid := Color("#254852")
		draw_line(center + Vector2(x, -half), center + Vector2(x, half), grid)
		draw_line(center + Vector2(-half, x), center + Vector2(half, x), grid)
	for radius in [185, 282, 340, 350]:
		draw_arc(center, radius, 0, TAU, 180, Color("#385a61"), 1.4, true)
	for i in 120:
		var axis := Vector2.RIGHT.rotated(i * TAU / 120.0)
		var major := i % 10 == 0
		draw_line(center + axis * (324 if major else 340), center + axis * 350, GOLD if major else MUTED, 1.5, true)


func _icon(kind: StringName, p: Vector2) -> void:
	if kind == &"iron":
		for d in [Vector2(-11, 8), Vector2(11, 8), Vector2(0, -11)]:
			draw_circle(p + d, 10, GOLD, true, -1, true)
			draw_circle(p + d - Vector2(3, 3), 3, WHITE)
	else:
		var tint := Color("#c4dfeb") if kind == &"salt" else Color("#97d292")
		draw_rect(Rect2(p - Vector2(22, 19), Vector2(44, 38)), tint, false, 3)
		for sign_x in [-1, 1]:
			draw_line(p + Vector2(sign_x * 20, -17), p - Vector2(sign_x * 20, -17), tint, 3, true)
