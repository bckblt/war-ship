extends Panel

const Salvage := preload("res://combat/salvage.gd")
const Wreck := preload("res://combat/wreck.gd")
const GOLD := Color("#ffd382")
const TEXT := Color("#e1ebed")
const TEAL := Color("#79f0d4")
const MUTED := Color("#a5c0ca")
const INK := Color("#091c26ed")

@onready var salvage: Salvage = $"../../Salvage"


func _process(_delta: float) -> void:
	visible = salvage.captain.afloat()
	if visible:
		queue_redraw()


func _draw() -> void:
	if not salvage.captain.afloat():
		return
	var cargo := salvage.captain.cargo
	var used := salvage.used()
	size.y = 68.0 + max(1, cargo.size()) * 25.0
	_line(28, "AMBAR", GOLD)
	_line(28, "%d / %d" % [used, salvage.capacity], TEXT, true)
	var width := size.x - 32.0
	draw_rect(Rect2(16, 41, width, 6), Color("#324752"))
	draw_rect(Rect2(16, 41, width * used / salvage.capacity, 6), TEAL)
	if salvage.capacity <= 32:
		for i in range(1, salvage.capacity):
			draw_rect(Rect2(16 + width * i / salvage.capacity, 41, 2, 6), INK)
	var y := 73.0
	if cargo.is_empty():
		_line(y, "Ambar boş", MUTED)
	for crate in cargo.values():
		_line(y, "%s  ×  %d" % [Salvage.NAMES[crate.kind], crate.units], TEXT)
		_line(y, "%d yer" % crate.space, MUTED, true)
		y += 25
	for wreck in salvage.wrecks.values():
		if is_instance_valid(wreck) and wreck.visible and not wreck.crates.is_empty():
			_marker(wreck)


func _line(y: float, text: String, color: Color, right := false) -> void:
	var align := HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(get_theme_default_font(), Vector2(16, y), text, align, size.x - 32, 16, color)


func _marker(wreck: Wreck) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(wreck.global_position):
		return
	var p := camera.unproject_position(wreck.global_position) - global_position
	var offset := wreck.global_position - salvage.captain.body.global_position
	var distance := Vector2(offset.x, offset.z).length()
	var caption := "ENKAZ   ·   %d m   ·   %d sandık" % [roundi(distance), wreck.crates.size()]
	var w := 246.0
	var above := p.y + global_position.y > 210
	var dy := -1.0 if above else 1.0
	var box := Rect2(p + Vector2(-w / 2.0, 100 * dy - 18), Vector2(w, 36))
	draw_line(p + Vector2(0, 46 * dy), p + Vector2(0, 82 * dy), GOLD, 2)
	draw_rect(box, INK)
	draw_rect(Rect2(box.position, Vector2(w, 2)), GOLD)
	draw_string(get_theme_default_font(), box.position + Vector2(0, 24), caption, HORIZONTAL_ALIGNMENT_CENTER, w, 16, GOLD)
