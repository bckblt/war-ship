extends "res://voyage/panel.gd"

const Manifest := preload("res://voyage/manifest.gd")
const ITEMS := {&"iron": "Demir gülle", &"chain": "Zincirli gülle", &"fire": "Yangın güllesi", &"salt": "Tuz", &"tea": "Çay"}
const SUPPLIES := {&"wood": "Odun", &"cloth": "Bez", &"rope": "Halat"}
const TIPS := {
	&"iron": "12’li takım", &"chain": "Yelken hasarı", &"fire": "Aralıklı hasar",
	&"salt": "Sandık başına 1 yer", &"tea": "Sandık başına 2 yer",
	&"wood": "Gövde  ·  1 yer", &"cloth": "Yelken  ·  1 yer", &"rope": "Her onarımda 1 yer",
}

signal depart
var plan: Manifest
var message := ""
var supplies := false


func setup(manifest: Manifest) -> void:
	plan = manifest
	var camera: Camera3D = $Preview/Stage/Camera
	camera.position = Vector3(-65, 38, -38)
	camera.look_at(Vector3(-1, 13, 1.5))
	_button("CargoTab", "Sefer yükü", Rect2(1308, 209, 196, 52), _switch.bind(false))
	_button("RepairTab", "Onarım", Rect2(1518, 209, 232, 52), _switch.bind(true))
	for tab in [ITEMS, SUPPLIES]:
		var row := 0
		for kind in tab:
			var y := 324 + row * 64
			_button(kind + "_less", "−", Rect2(1510, y, 54, 54), _change.bind(kind, -1))
			_button(kind + "_more", "+", Rect2(1696, y, 54, 54), _change.bind(kind, 1))
			row += 1
	if not plan.ship_owned:
		$Preview.hide()
		_button("Restart", "Yeni deneme profili", Rect2(322, 460, 420, 76), _restart)
	elif not plan.anchor_owned:
		_button("Repair", "Çapayı yenile", Rect2(718, 893, 258, 64), _repair)
	_button("Cancel", "İptal", Rect2(1094, 860, 210, 76), _cancel)
	_button("Launch", "Denize açıl    →", Rect2(1324, 860, 426, 76), depart.emit, true)
	refresh()


func _restart() -> void:
	get_tree().reload_current_scene.call_deferred()


func _switch(show_supplies: bool) -> void:
	supplies = show_supplies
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
	for tab: Button in [$CargoTab, $RepairTab]:
		tab.disabled = (tab == $RepairTab) == supplies
		tab.add_theme_color_override("font_disabled_color", MINT)
	$RepairTab.text = "Onarım  ·  %d" % (plan.draft.wood + plan.draft.cloth + plan.draft.rope)
	for kind in Manifest.STEP:
		get_node(kind + "_less").visible = SUPPLIES.has(kind) == supplies
		get_node(kind + "_more").visible = SUPPLIES.has(kind) == supplies
		get_node(kind + "_less").disabled = plan.draft[kind] == 0
		get_node(kind + "_more").disabled = not plan.ship_owned or plan.draft[kind] + Manifest.STEP[kind] > plan.stock[kind] or (
			kind in Manifest.ROUNDS and plan.rounds() >= Manifest.MAGAZINE)
	$Launch.disabled = not plan.problem().is_empty()
	queue_redraw()


func _draw() -> void:
	if plan == null:
		return
	_chart()
	if not plan.ship_owned:
		_text(182, 410, "Korvet battı", 44, ALERT, 700)
		_text(182, 586, "Yeni profil, deneme deposunu sıfırlar.", 22, WHITE, 700)
	elif not plan.anchor_owned:
		_text(718, 867, "ÇAPA KAYIP", 18, ALERT)
	_text(106, 100, "BLACK  TIDE", 38, GOLD)
	_text(1044, 94, "SEFER MODU", 18, MUTED)
	draw_rect(Rect2(1212, 57, 244, 57), Color("#153f43"))
	draw_circle(Vector2(1243, 85), 6, MINT)
	_text(1262, 93, "PvE    /    Botlar", 22, MINT)
	_text(1510, 93, "PvPvE    /    Kilitli", 22, MUTED)
	draw_line(Vector2(106, 141), Vector2(1814, 141), EDGE, 2)
	if plan.ship_owned:
		_text(106, 861, "SEÇİLİ GEMİ     /     F3", 18, GOLD)
		_text(104, 927, "Korvet", 58, WHITE)
		_text(108, 975, "%d top     ·     240 gövde     ·     3 direk" % plan.guns, 23, MUTED)
	_text(108, 1030, "Depo     /     Odun  %d      Bez  %d      Halat  %d" % [
		plan.stock.get(&"wood", 0), plan.stock.get(&"cloth", 0), plan.stock.get(&"rope", 0)], 22, MINT)
	draw_rect(Rect2(1044, 185, 756, 805), Color("#102934"))
	draw_rect(Rect2(1044, 185, 756, 3), GOLD)
	_text(1094, 254, "İskele", 44, WHITE)
	_text(1094, 301, "GÜVENLİ DEPO", 18, MUTED)
	_text(1365, 301, "STOK", 18, MUTED, 116)
	_text(1510, 301, "GEMİYE AYRILAN", 18, GOLD, 240)
	var y := 351
	var list := SUPPLIES if supplies else ITEMS
	for kind in list:
		draw_line(Vector2(1094, y - 32), Vector2(1750, y - 32), EDGE, 1)
		_icon(kind, Vector2(1120, y))
		_text(1169, y - 1, list[kind], 22, WHITE)
		_text(1169, y + 21, TIPS[kind], 16, MUTED)
		_text(1365, y + 8, str(plan.stock[kind]), 24, MUTED, 116)
		_text(1564, y + 10, str(plan.draft[kind]), 28, GOLD if plan.draft[kind] else MUTED, 132)
		y += 64
	if supplies:
		draw_line(Vector2(1094, 511), Vector2(1750, 511), EDGE, 1)
		_text(1094, 547, "R    DENİZDE ONARIM", 18, GOLD)
		_text(1094, 585, "Gövde     1 odun  +  1 halat", 20, WHITE)
		_text(1094, 617, "Yelken     1 bez     +  1 halat", 20, WHITE)
		_text(1650, 585, "%d sn" % Manifest.Battle.Repairs.HULL_SECONDS, 20, MINT, 100)
		_text(1650, 617, "%d sn" % Manifest.Battle.Repairs.SAIL_SECONDS, 20, MINT, 100)
	draw_line(Vector2(1094, 643), Vector2(1750, 643), EDGE, 1)
	_gauge(1094, "Ambar", plan.used(), plan.capacity, "yer")
	_gauge(1440, "Cephanelik", plan.rounds(), Manifest.MAGAZINE, "gülle")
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
	if kind == &"wood":
		for dy in [-12, 0, 12]:
			draw_rect(Rect2(p + Vector2(-20, dy - 4), Vector2(40, 8)), GOLD)
			draw_circle(p + Vector2(-14, dy), 1.5, INK)
			draw_circle(p + Vector2(14, dy), 1.5, INK)
	elif kind == &"cloth":
		for dy in [7, 0, -7]:
			var sheet := Rect2(p + Vector2(-18, dy - 10), Vector2(36, 20))
			draw_rect(sheet, Color("#90c7db"))
			draw_rect(sheet, INK, false, 2)
		draw_line(p + Vector2(-10, -16), p + Vector2(-10, 2), WHITE, 3)
	elif kind == &"rope":
		for radius in [5, 11, 17]:
			draw_arc(p, radius, 0, TAU, 36, Color("#f0e0b4"), 3.5, true)
		draw_line(p + Vector2(0, 17), p + Vector2(22, 17), Color("#f0e0b4"), 3.5, true)
	elif kind == &"fire":
		draw_circle(p + Vector2(0, 6), 12, ALERT, true, -1, true)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-12, 5), p + Vector2(-7, -11),
			p + Vector2(-3, -5), p + Vector2(2, -20), p + Vector2(12, 5)]), ALERT)
		draw_circle(p + Vector2(1, 8), 7, GOLD, true, -1, true)
	elif kind == &"chain":
		draw_line(p + Vector2(-14, 7), p + Vector2(14, -7), MINT, 4)
		for end in [p + Vector2(-14, 7), p + Vector2(14, -7)]:
			draw_circle(end, 9, MINT, true, -1, true)
			draw_circle(end, 5, INK, true, -1, true)
	elif kind == &"iron":
		for d in [Vector2(-11, 8), Vector2(11, 8), Vector2(0, -11)]:
			draw_circle(p + d, 10, GOLD, true, -1, true)
			draw_circle(p + d - Vector2(3, 3), 3, WHITE)
	else:
		var tint := Color("#c4dfeb") if kind == &"salt" else Color("#97d292")
		draw_rect(Rect2(p - Vector2(22, 19), Vector2(44, 38)), tint, false, 3)
		for sign_x in [-1, 1]:
			draw_line(p + Vector2(sign_x * 20, -17), p - Vector2(sign_x * 20, -17), tint, 3, true)
