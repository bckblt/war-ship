extends Panel
## Both batteries remain visible after the captain releases the aim button.

const Cannon := preload("res://combat/cannon.gd")
const Aim := preload("res://combat/broadside_aim.gd")
const READY := Color("#79f0d4")
const GOLD := Color("#ffd382")
const EMPTY := Color("#ffac87")
const TRACK := Color("#304650")
const TEXT := Color("#e1ebed")

@onready var _cannon: Cannon = $"../../Cannon"
@onready var _aim: Aim = $"../../BroadsideAim"


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var mid := size.x / 2.0
	_draw_bank(Aim.Broadside.PORT, "İSKELE", 18.0, mid - 98.0)
	_draw_bank(Aim.Broadside.STARBOARD, "SANCAK", mid + 80.0, mid - 98.0)
	for x in [mid - 62, mid + 62]:
		draw_line(Vector2(x, 10), Vector2(x, size.y - 10), TRACK, 1.0)
	var chain := _cannon.selected == Cannon.Ammo.CHAIN
	var fire := _cannon.selected == Cannon.Ammo.FIRE
	var tint := Color("#92ccff") if chain else GOLD
	if fire:
		tint = Color("#ff915e")
	if _cannon.available() <= 0:
		tint = EMPTY
	var font := get_theme_default_font()
	var label: String = ["1  DEMİR", "2  ZİNCİR", "3  YANGIN"][_cannon.selected]
	draw_string(font, Vector2(mid - 61, 21), label, HORIZONTAL_ALIGNMENT_CENTER, 122, 13, TEXT)
	var amount := str(_cannon.available())
	var width := font.get_string_size(amount, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
	var start := mid - (width + 31.0) * 0.5
	if fire:
		draw_circle(Vector2(start + 11, 43), 9, tint, true, -1, true)
		draw_colored_polygon(PackedVector2Array([Vector2(start + 2, 43), Vector2(start + 14, 27), Vector2(start + 20, 43)]), tint)
		draw_circle(Vector2(start + 11, 45), 5, GOLD, true, -1, true)
	elif chain:
		draw_line(Vector2(start + 5, 42), Vector2(start + 21, 42), tint, 2.5)
		for x in [5, 21]:
			draw_circle(Vector2(start + x, 42), 5.0, tint, true, -1.0, true)
	else:
		for p in [Vector2(6, 46), Vector2(17, 46), Vector2(11.5, 36)]:
			draw_circle(p + Vector2(start, 0), 4.7, tint, true, -1.0, true)
	draw_string(font, Vector2(start + 31, 50), amount, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, tint)


func _draw_bank(side: Aim.Broadside, caption: String, x: float, width: float) -> void:
	var bank := _cannon.battery(side)
	var count := _cannon.salvo_size(side)
	var total := bank.guns.size()
	var tint := READY if count == total else GOLD
	var status := "%d/%d hazır" % [count, total]
	var filled := float(count)
	if not bank.is_ready():
		status = "Dolum  %.1f sn" % (ceilf(bank.remaining * 10.0) / 10.0)
		filled = total * (1.0 - bank.remaining / _cannon.reload_seconds)
	elif count == 0:
		status = "Gülle yok"
		tint = EMPTY
	var selected := _aim.side == side
	if selected:
		draw_rect(Rect2(x - 8, 5, width + 16, size.y - 10), Color(tint, 0.09))
	var font := get_theme_default_font()
	draw_string(font, Vector2(x, 29), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, tint if selected else TEXT)
	draw_string(font, Vector2(x, 29), status, HORIZONTAL_ALIGNMENT_RIGHT, width, 17, tint)
	var step := (width + 4.0) / total
	for i in total:
		var cell := Rect2(x + i * step, 40, step - 4.0, 7)
		draw_rect(cell, TRACK)
		if filled > i:
			cell.size.x *= minf(1.0, filled - i)
			draw_rect(cell, tint)
