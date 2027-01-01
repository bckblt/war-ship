extends Control
## A camera-scale trace keeps a 17 cm iron shot readable at the tactical zoom.
const Cannon := preload("res://combat/cannon.gd")
const Shot := preload("res://combat/iron_shot.gd")
const GOLD := Color("#ffd382")
const SEA := Color("#96e9ff")
const INK := Color("#0b1d26ed")
const DISPLAY_S := 1.35

@onready var _cannon: Cannon = $"../../Cannon"
var _last: Shot.Impact
var _remaining := 0.0


func _ready() -> void:
	_cannon.impacted.connect(_mark)


func _mark(hit: Shot.Impact) -> void:
	_last = hit
	_remaining = DISPLAY_S


func _process(delta: float) -> void:
	_remaining = maxf(0.0, _remaining - delta)
	visible = _remaining > 0.0 or _cannon.get_child_count() > 0
	if visible:
		queue_redraw()


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	for shot: Shot in _cannon.get_children():
		if not shot.is_queued_for_deletion():
			_draw_shot(camera, shot)
	if _remaining > 0.0 and camera.is_position_in_frustum(_last.position):
		_draw_contact(camera.unproject_position(_last.position))


func _draw_shot(camera: Camera3D, shot: Shot) -> void:
	var head := camera.unproject_position(shot.global_position)
	var prev := head
	for i in range(1, 10):
		var t := maxf(0.0, shot.age - i * 0.018)
		var p := camera.unproject_position(shot.position_at(t))
		var strength := 1.0 - i * 0.1
		draw_line(prev, p, Color(GOLD, strength), 1.0 + strength * 3.0, true)
		prev = p
		if t <= 0.0:
			break
	draw_circle(head, 5.5, GOLD, true, -1.0, true)
	draw_circle(head, 4.0, Color("#131a1e"), true, -1.0, true)
	draw_circle(head + Vector2(-1.0, -1.5), 1.4, Color("#d2d2c2"), true, -1.0, true)


func _draw_contact(point: Vector2) -> void:
	var water := _last.kind == Shot.Kind.WATER
	var color := SEA if water else GOLD
	var text := "SUYA DÜŞTÜ" if water else "GÖVDEYE İSABET"
	if _last.kind == Shot.Kind.OBSTACLE:
		text = "ENGELE ÇARPTI"
	var alpha := smoothstep(0.0, 0.3, _remaining)
	var radius := 12.0 + 15.0 * smoothstep(0.0, 0.35, DISPLAY_S - _remaining)
	for i in 4:
		var a := i * PI / 2.0
		draw_arc(point, radius, a + 0.2, a + PI / 2.0 - 0.2, 16, Color(INK, 0.65 * alpha), 4.0, true)
		draw_arc(point, radius, a + 0.2, a + PI / 2.0 - 0.2, 16, Color(color, alpha), 2.0, true)
	var font := get_theme_default_font()
	var bounds := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	var box := Rect2(Vector2.ZERO, bounds + Vector2(22, 12))
	var center := point - Vector2(0, 55.0)
	if center.y < 145.0:
		center.y = point.y + 55.0
	box.position = (center - box.size * 0.5).clamp(Vector2.ZERO, size - box.size).round()
	draw_rect(box, Color(INK, 0.93 * alpha))
	draw_line(box.position, box.position + Vector2(box.size.x, 0), Color(color, alpha), 2.0)
	draw_string(font, box.position + Vector2(11, 6 + font.get_ascent(16)), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(color, alpha))
