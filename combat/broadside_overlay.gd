extends Control
## Project both range sectors with the same sea plane and axes used for firing.

const Aim := preload("res://combat/broadside_aim.gd")
const Cannon := preload("res://combat/cannon.gd")
const ACTIVE := Color("#79f0d4")
const IDLE := Color("#c2d9dc")
const INVALID := Color("#ffac87")
const SHADOW := Color("#071920ac")
const STEPS := 40

@onready var aim: Aim = $"../../BroadsideAim"
@onready var _cannon: Cannon = $"../../Cannon"
@onready var _status: Label = $Status
var _confirmed := Aim.Broadside.NONE
var _fired_count := 0
var _remaining := 0.0


func _ready() -> void:
	_cannon.salvo_fired.connect(_on_salvo)


func _on_salvo(side: Aim.Broadside, shots: Array) -> void:
	_confirmed = side
	_fired_count = shots.size()
	_remaining = 0.6


func _process(delta: float) -> void:
	visible = aim.state != Aim.State.INACTIVE
	if not visible:
		_remaining = 0.0
		return
	_remaining = maxf(0.0, _remaining - delta)
	_status.text = _message()
	_status.modulate = _aim_color()
	queue_redraw()


func _aim_color() -> Color:
	if aim.state != Aim.State.READY:
		return INVALID
	if _cannon.salvo_size(aim.side) > 0:
		return ACTIVE
	return Color("#ffd382") if _cannon.available() > 0 else INVALID


func _message() -> String:
	match aim.state:
		Aim.State.UI: return "Arayüz üzerinde ateş edilemez"
		Aim.State.NO_SURFACE: return "İmleci denize getir"
		Aim.State.TOO_CLOSE: return "Çok yakın   ·   En az %d m uzaklığı seç" % Aim.INNER_RADIUS_M
		Aim.State.BOW: return "PRUVA   ·   Bordayı hedefe çevir"
		Aim.State.STERN: return "KIÇ   ·   Bordayı hedefe çevir"
	var action := "Sol tık ile ateş  ·  %d top" % _cannon.salvo_size(aim.side)
	if aim.state == Aim.State.OUT_OF_RANGE:
		action = "Menzil dışında"
	elif _remaining > 0.0 and aim.side == _confirmed:
		action = "%d top ateşlendi" % _fired_count
	elif _cannon.available() == 0:
		action = "Gülle yok"
	elif not _cannon.battery(aim.side).is_ready():
		action = "Borda doluyor"
	return "%s   ·   %.1f / %d m      |      %s" % [
		_name_for(aim.side), aim.distance_m, aim.range_m(aim.side), action]


func _name_for(board: Aim.Broadside) -> String:
	return "İSKELE" if board == Aim.Broadside.PORT else "SANCAK"


func _draw() -> void:
	if aim.state == Aim.State.INACTIVE:
		return
	_draw_sector(Aim.Broadside.PORT)
	_draw_sector(Aim.Broadside.STARBOARD)
	if aim.state in [Aim.State.UI, Aim.State.NO_SURFACE]:
		return
	var color := _aim_color()
	var center := aim.camera.unproject_position(aim.origin)
	var direction := (aim.cursor - center).normalized()
	if aim.state == Aim.State.READY:
		var muzzle := aim.origin + (aim.aim_point - aim.origin).normalized() * Aim.INNER_RADIUS_M
		draw_dashed_line(aim.camera.unproject_position(muzzle), aim.cursor - direction * 19, color, 1.6, 8.0)
	_draw_reticle(color)


func _draw_sector(board: Aim.Broadside) -> void:
	var selected := aim.side == board
	var color := IDLE
	if selected:
		color = _aim_color()
	var center := aim.camera.unproject_position(aim.origin)
	var beam := aim.starboard * board
	var limit := aim.half_angle_rad(board)
	var radius := aim.range_m(board)
	var arc := PackedVector2Array()
	var inner := PackedVector2Array()
	var ticks := PackedVector2Array()
	for i in STEPS + 1:
		var ray := beam.rotated(Vector3.UP, lerpf(-limit, limit, float(i) / STEPS))
		var edge := aim.camera.unproject_position(aim.origin + ray * radius)
		arc.append(edge)
		inner.append(aim.camera.unproject_position(aim.origin + ray * Aim.INNER_RADIUS_M))
		if i % 4 == 0:
			ticks.append(edge)
			ticks.append(edge.move_toward(center, 14.0 if i == STEPS / 2 else 7.0))
	inner.reverse()
	draw_colored_polygon(arc + inner, Color(color, 0.12 if selected else 0.045))
	var stroke := Color(color, 0.95 if selected else 0.57)
	draw_polyline(arc, SHADOW, 4.0 if selected else 2.5, true)
	draw_polyline(arc, stroke, 2.5 if selected else 1.5, true)
	draw_multiline(ticks, stroke, 1.6, true)
	draw_line(inner[-1], arc[0], stroke, 1.5, true)
	draw_line(inner[0], arc[-1], stroke, 1.5, true)
	var middle := arc[STEPS / 2]
	var label := middle + (middle - center).normalized() * 52.0
	var font := get_theme_default_font()
	var caption := _name_for(board)
	var bounds := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
	var pos := label + Vector2(-bounds.x, bounds.y * 0.55) * 0.5
	if label.distance_to(aim.cursor) > 70.0 and get_rect().grow(-45).has_point(label):
		draw_string_outline(font, pos, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, SHADOW)
		draw_string(font, pos, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, color)


func _draw_reticle(color: Color) -> void:
	draw_arc(aim.cursor, 13.0, 0.0, TAU, 40, SHADOW, 5.0, true)
	draw_arc(aim.cursor, 13.0, 0.0, TAU, 40, color, 2.0, true)
	for axis in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var a: Vector2 = aim.cursor + axis * 8.0
		var b: Vector2 = aim.cursor + axis * 20.0
		draw_line(a, b, SHADOW, 5.0, true)
		draw_line(a, b, color, 2.0, true)
