extends Panel

const Salvage := preload("res://combat/salvage.gd")
const Looting := preload("res://combat/looting.gd")
const Repairs := preload("res://combat/repairs.gd")
const Part := Repairs.Part
const Wreck := preload("res://combat/wreck.gd")
const Block := Looting.Block
const HINTS := {
	Block.LOST: "Çapa yok    ·    Yük alınamaz",
	Block.SUNK: "Gemi battı",
	Block.UNAVAILABLE: "Sandık alınamıyor",
	Block.DISTANCE: "Enkaza yaklaş",
	Block.SAILS: "S    Yelkenleri topla",
	Block.ANCHOR: "X    Demir at",
	Block.DROPPING: "Çapa iniyor",
	Block.RETRIEVING: "Çapa toplanıyor",
	Block.SPACE: "Ambarda yer yok",
}
const GOLD := Color("#ffd382")
const TEXT := Color("#e1ebed")
const TEAL := Color("#79f0d4")
const MUTED := Color("#a5c0ca")
const INK := Color("#091c26ed")

@onready var looting: Looting = $"../../Looting"
@onready var salvage: Salvage = $"../../Salvage"
@onready var repairs: Repairs = $"../../Repairs"


func _process(_delta: float) -> void:
	visible = salvage.captain.afloat()
	if visible:
		queue_redraw()


func _draw() -> void:
	if not salvage.captain.afloat():
		return
	var cargo := salvage.captain.cargo
	var used := salvage.used()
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
		y += 25
	var totals: Dictionary[StringName, Vector2i] = {}
	for crate in cargo.values():
		totals[crate.kind] = totals.get(crate.kind, Vector2i.ZERO) + Vector2i(crate.units, crate.space)
	for kind in totals:
		_line(y, "%s  ×  %d" % [Salvage.NAMES[kind], totals[kind].x], TEXT)
		_line(y, "%d yer" % totals[kind].y, MUTED, true)
		y += 25
	size.y = _draw_selection(_draw_repairs(y))
	for wreck in salvage.wrecks.values():
		if is_instance_valid(wreck) and wreck.visible and not wreck.crates.is_empty():
			_marker(wreck)


func _draw_repairs(y: float) -> float:
	var working := repairs.active != Part.NONE
	var part := repairs.active if working else repairs.next_part()
	if part == Part.NONE and repairs.notice.is_empty():
		return y
	var width := size.x - 32
	draw_line(Vector2(16, y - 6), Vector2(16 + width, y - 6), Color("#435a64"))
	y += 19
	if part != Part.NONE:
		var hull := part == Part.HULL
		var material := repairs.material(part)
		var count := repairs.amount(material)
		var ropes := repairs.amount(&"rope")
		var color := TEAL if count > 0 and ropes > 0 else GOLD
		var prefix := "ONARIM" if working else "[R] ONAR"
		_line(y, prefix + ("  ·  GÖVDE" if hull else "  ·  YELKEN"), color)
		var seconds := repairs.duration(part)
		_line(y, "%.1f sn" % (seconds - repairs.elapsed), TEXT, true)
		y += 26
		_line(y, "%s   %d / 1" % [Salvage.NAMES[material], count], TEXT if count else GOLD)
		_line(y, "Halat   %d / 1" % ropes, TEXT if ropes else GOLD, true)
		y += 25
		if hull:
			_line(y, "Denizde sınır   %d / %d" % [repairs.ceiling_hp(), repairs.captain.maximum], MUTED)
			y += 25
		if working:
			draw_rect(Rect2(16, y - 9, width, 6), Color("#324752"))
			draw_rect(Rect2(16, y - 9, width * repairs.elapsed / seconds, 6), TEAL)
			y += 15
	if not repairs.notice.is_empty():
		_line(y, repairs.notice, TEXT)
		y += 25
	return y


func _draw_selection(y: float) -> float:
	var wreck := looting.focus
	if is_instance_valid(wreck) and wreck.crates.has(looting.selected_id):
		var distance := looting.distance_to(wreck)
		var close := distance <= looting.range_m
		var tint := TEAL if close else GOLD
		draw_rect(Rect2(16, y - 4, size.x - 32, 1), Color("#435a64"))
		y += 24
		_line(y, "ENKAZ", tint)
		_line(y, "%.1f / %.1f m" % [distance, looting.range_m], tint, true)
		if close:
			for id in wreck.crates:
				var crate: Dictionary = wreck.crates[id]
				var selected: bool = id == looting.selected_id
				y += 27
				if selected:
					draw_rect(Rect2(9, y - 19, size.x - 18, 26), Color("#215358"))
				draw_rect(Rect2(17, y - 11, 9, 9), Wreck.COLORS[crate.kind])
				_line(y, "    %s  ×  %d" % [Salvage.NAMES[crate.kind], crate.units], TEXT if selected else MUTED)
				_line(y, "%d yer" % crate.space, TEXT if selected else MUTED, true)
		y += 32
		if looting.active:
			_line(y, "Aktarılıyor", TEAL)
			_line(y, "%.1f sn" % (looting.transfer_seconds - looting.elapsed), TEAL, true)
			var width := size.x - 32.0
			draw_rect(Rect2(16, y + 11, width, 6), Color("#324752"))
			draw_rect(Rect2(16, y + 11, width * looting.elapsed / looting.transfer_seconds, 6), TEAL)
			y += 21
		else:
			var reason := looting.blocker()
			if close and wreck.crates.size() > 1:
				_line(y, "Q / E    Sandık seç", MUTED)
				y += 25
			if reason == Block.NONE:
				_line(y, "F    Ambara al", TEAL)
				_line(y, "%.1f sn" % looting.transfer_seconds, TEAL, true)
			else:
				_line(y, HINTS[reason], GOLD)
		y += 25
	if not looting.notice.is_empty():
		_line(y, looting.notice, TEXT)
		y += 25
	return y - 5


func _line(y: float, text: String, color: Color, right := false) -> void:
	var align := HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(get_theme_default_font(), Vector2(16, y), text, align, size.x - 32, 16, color)


func _marker(wreck: Wreck) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(wreck.global_position):
		return
	var p := camera.unproject_position(wreck.global_position) - global_position
	var distance := looting.distance_to(wreck)
	var tint := TEAL if looting.focus == wreck and distance <= looting.range_m else GOLD
	var caption := "ENKAZ   ·   %d m   ·   %d sandık" % [roundi(distance), wreck.crates.size()]
	var w := 246.0
	var above := p.y + global_position.y > 210
	var dy := -1.0 if above else 1.0
	var box := Rect2(p + Vector2(-w / 2.0, 100 * dy - 18), Vector2(w, 36))
	draw_line(p + Vector2(0, 46 * dy), p + Vector2(0, 82 * dy), tint, 2)
	draw_rect(box, INK)
	draw_rect(Rect2(box.position, Vector2(w, 2)), tint)
	draw_string(get_theme_default_font(), box.position + Vector2(0, 24), caption, HORIZONTAL_ALIGNMENT_CENTER, w, 16, tint)
