extends Panel
## Show exact health, the last salvo's lost portion and an explicit critical warning.

const Combat := preload("res://combat/hull_combat.gd")
const DANGER := Color("#ff8b70")
const GOLD := Color("#ffd382")
const TEXT := Color("#e1ebed")

var hull: Combat.Hull
var caption: String
var distance := -1
var _trail := 1.0
var _hold := 0.0
var _previous := 1.0
var _burning := false
var _cleared := 0.0


func _process(delta: float) -> void:
	if hull == null or not visible:
		return
	if distance < 0:
		if _burning and hull.fire == null and hull.afloat():
			_cleared = 1.5
		_burning = hull.fire != null
		_cleared = 0.0 if _burning or not hull.afloat() else maxf(_cleared - delta, 0.0)
		offset_top = -242.0 if _burning or _cleared > 0 else -212.0
	var ratio := float(hull.health) / hull.maximum
	if ratio < _previous:
		_hold = 0.4
	_previous = ratio
	_hold = maxf(0.0, _hold - delta)
	if _hold == 0.0:
		_trail = move_toward(_trail, ratio, delta * 0.8)
	queue_redraw()


func _draw() -> void:
	if hull == null:
		return
	var tint := Color("#79f0d4") if distance < 0 else GOLD
	var title := caption
	if not hull.intent.is_empty() and not hull.heavy_damage():
		title += "  ·  " + hull.intent
	if distance >= 0:
		title += "  ·  %d m" % distance
	if hull.heavy_damage():
		title += "  ·  AĞIR" if hull.sail_condition() < 1.0 else "  ·  AĞIR HASAR"
		tint = DANGER
	var font := get_theme_default_font()
	var pos := Vector2(14, 24)
	var width := size.x - 28.0
	var amount := "%d / %d" % [hull.health, hull.maximum]
	var rig := hull.sail_condition()
	if rig < 1.0:
		draw_string(font, pos, "YELKEN %%%d" % roundi(rig * 100), HORIZONTAL_ALIGNMENT_RIGHT, width - 92, 14, Color("#92ccff"))
	draw_string(font, pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, tint)
	draw_string(font, pos, amount, HORIZONTAL_ALIGNMENT_RIGHT, width, 16, TEXT)
	var bar := Rect2(14, 34, width, 6)
	draw_rect(bar, Color("#324752"))
	bar.size.x = width * _trail
	draw_rect(bar, Color("#c45b45"))
	bar.size.x = width * hull.health / hull.maximum
	draw_rect(bar, tint)
	for i in range(1, 10):
		draw_rect(Rect2(14 + width * i / 10.0, 34, 2, 6), Color("#0b1d26"))
	if hull.fire != null:
		var fire := hull.fire
		draw_rect(Rect2(12, 48, width + 4, 25), Color("#552620"))
		var label := "YANGIN   %d sn" % ceili(fire.remaining())
		draw_string(font, Vector2(21, 66), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#ffb477"))
		var action := "[G]  Söndür" if distance < 0 else "%d darbe kaldı" % fire.ticks_left
		draw_string(font, Vector2(14, 66), action, HORIZONTAL_ALIGNMENT_RIGHT, width - 8, 14, TEXT)
		draw_rect(Rect2(12, 73, (width + 4) * (1.0 - fire.until_tick / Combat.FIRE_INTERVAL), 2), DANGER)
	elif _cleared > 0.0:
		draw_string(font, Vector2(14, 66), "YANGIN SÖNDÜ", HORIZONTAL_ALIGNMENT_CENTER, width, 15, Color("#79f0d4"))
