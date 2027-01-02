extends Control
## A camera-scale trace keeps a 17 cm iron shot readable at the tactical zoom.
const Cannon := preload("res://combat/cannon.gd")
const Shot := preload("res://combat/iron_shot.gd")
const GOLD := Color("#ffd382")
const SEA := Color("#96e9ff")
const FLAME := Color("#ff743a")
const INK := Color("#0b1d26ed")
const DISPLAY_S := 1.35

class Salvo:
	var contacts: Array[Shot.Impact] = []
	var remaining := 0.0
	var rig := 0
	var incendiary := 0
	var hull := 0
	var water := 0
	var obstacles := 0

	func caption() -> String:
		var parts := PackedStringArray()
		if incendiary > 0:
			parts.append("%d YANGIN İSABETİ" % incendiary)
		if rig > 0:
			parts.append("%d YELKEN İSABETİ" % rig)
		if hull > 0:
			parts.append("%d İSABET" % hull)
		if water > 0:
			parts.append("%d GÜLLE SUYA DÜŞTÜ" % water)
		if obstacles > 0:
			parts.append("%d GÜLLE ENGELE ÇARPTI" % obstacles)
		return "   ·   ".join(parts)

@onready var _cannon: Cannon = $"../../Cannon"
var _markers: Array[Salvo] = []
var launchers: Array[Cannon] = []


func _ready() -> void:
	watch(_cannon)


func watch(launcher: Cannon) -> void:
	launchers.append(launcher)
	launcher.salvo_fired.connect(_track_salvo)


func _track_salvo(_side: int, shots: Array[Shot]) -> void:
	# Salvos can overlap in flight. Each shot contributes only to its own caption.
	var group := Salvo.new()
	for shot in shots:
		shot.impacted.connect(_mark.bind(group), CONNECT_ONE_SHOT)


func _mark(hit: Shot.Impact, group: Salvo) -> void:
	if group.remaining <= 0.0:
		_markers.append(group)
	group.remaining = DISPLAY_S
	group.contacts.append(hit)
	match hit.kind:
		Shot.Kind.RIG: group.rig += 1
		Shot.Kind.HULL:
			if hit.ammo == Shot.Ammo.CHAIN:
				group.obstacles += 1
			elif hit.ammo == Shot.Ammo.FIRE:
				group.incendiary += 1
			else:
				group.hull += 1
		Shot.Kind.WATER: group.water += 1
		Shot.Kind.OBSTACLE: group.obstacles += 1


func _process(delta: float) -> void:
	for i in range(_markers.size() - 1, -1, -1):
		_markers[i].remaining -= delta
		if _markers[i].remaining <= 0.0:
			_markers.remove_at(i)
	visible = not _markers.is_empty()
	for launcher in launchers:
		visible = visible or launcher.get_child_count() > 0
	if visible:
		queue_redraw()


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	for launcher in launchers:
		for shot: Shot in launcher.get_children():
			if not shot.is_queued_for_deletion():
				_draw_shot(camera, shot)
	for group in _markers:
		_draw_contacts(camera, group)


func _draw_shot(camera: Camera3D, shot: Shot) -> void:
	var head := camera.unproject_position(shot.global_position)
	var prev := head
	var trail := FLAME if shot.ammo == Shot.Ammo.FIRE else GOLD
	for i in range(1, 10):
		var t := maxf(0.0, shot.age - i * 0.018)
		var p := camera.unproject_position(shot.position_at(t))
		var strength := 1.0 - i * 0.1
		draw_line(prev, p, Color(trail, strength), 1.0 + strength * 3.0, true)
		prev = p
		if t <= 0.0:
			break
	if shot.ammo == Shot.Ammo.CHAIN:
		var d := Vector2.RIGHT.rotated(shot.age * 9) * 6
		draw_line(head - d, head + d, SEA, 2.0)
		for end in [head - d, head + d]:
			draw_circle(end, 4.5, SEA, true, -1.0, true)
			draw_circle(end, 3, INK, true, -1.0, true)
		return
	if shot.ammo == Shot.Ammo.FIRE:
		draw_circle(head, 9, Color(FLAME, 0.38), true, -1, true)
		draw_circle(head, 6, FLAME, true, -1, true)
		draw_circle(head, 3, Color("#fff6bd"), true, -1, true)
		return
	draw_circle(head, 5.5, GOLD, true, -1.0, true)
	draw_circle(head, 4.0, Color("#131a1e"), true, -1.0, true)
	draw_circle(head + Vector2(-1.0, -1.5), 1.4, Color("#d2d2c2"), true, -1.0, true)


func _draw_contacts(camera: Camera3D, group: Salvo) -> void:
	var alpha := smoothstep(0.0, 0.3, group.remaining)
	var radius := 4.0 + 4.0 * smoothstep(0.0, 0.35, DISPLAY_S - group.remaining)
	var bounds_on_screen := Rect2()
	var any_visible := false
	for hit in group.contacts:
		if not camera.is_position_in_frustum(hit.position):
			continue
		var p := camera.unproject_position(hit.position)
		bounds_on_screen = bounds_on_screen.expand(p) if any_visible else Rect2(p, Vector2.ZERO)
		any_visible = true
		var tint := SEA if hit.kind == Shot.Kind.WATER else GOLD
		if hit.ammo == Shot.Ammo.FIRE and hit.kind == Shot.Kind.HULL:
			tint = FLAME
		draw_arc(p, radius, 0, TAU, 24, Color(INK, 0.7 * alpha), 4.0, true)
		draw_arc(p, radius, 0, TAU, 24, Color(tint, alpha), 2.0, true)
	if not any_visible:
		return
	var color := SEA if group.water == group.contacts.size() else GOLD
	if group.incendiary > 0:
		color = Color("#ffac72")
	var text := group.caption()
	var font := get_theme_default_font()
	var bounds := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	var box := Rect2(Vector2.ZERO, bounds + Vector2(22, 12))
	var center := Vector2(bounds_on_screen.get_center().x, bounds_on_screen.position.y - 40.0)
	if center.y < 145.0:
		center.y = bounds_on_screen.end.y + 40.0
	box.position = (center - box.size * 0.5).clamp(Vector2.ZERO, size - box.size).round()
	draw_rect(box, Color(INK, 0.93 * alpha))
	draw_line(box.position, box.position + Vector2(box.size.x, 0), Color(color, alpha), 2.0)
	draw_string(font, box.position + Vector2(11, 6 + font.get_ascent(16)), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(color, alpha))
