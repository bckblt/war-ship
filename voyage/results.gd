extends "res://voyage/panel.gd"

signal closed
const Manifest := preload("res://voyage/manifest.gd")
const AMMO_NAMES := {&"iron": "Demir gülle", &"chain": "Zincirli gülle", &"fire": "Yangın güllesi"}
const NAMES := Manifest.Battle.Salvage.NAMES
var plan: Manifest
var at_port: bool


func setup(profile: Manifest, fener: bool) -> void:
	name = "Results"
	plan = profile
	at_port = fener
	size = Vector2(1020, 850)
	set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_KEEP_SIZE)
	_button("Return", "İskeleye dön    →", Rect2(604, 726, 350, 70), closed.emit, true)


func _draw() -> void:
	if plan == null:
		return
	var accent := MINT if plan.ship_owned else ALERT
	var title := "Fener Limanı" if at_port else "Açık deniz"
	draw_rect(Rect2(-global_position, get_viewport_rect().size), Color("#03131db5"))
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0d2531"))
	draw_rect(Rect2(0, 0, size.x, 4), accent)
	_text(66, 67, "BLACK  TIDE     /     SEFER RAPORU", 20, GOLD)
	_text(64, 137, title if plan.ship_owned else "Korvet battı", 48, WHITE)
	_text(680, 127, "YÜK GÜVENDE" if plan.ship_owned else "YÜK KAYIP", 22, accent, 274)
	_text(67, 198, "Korvet   ·   %d top" % plan.guns if plan.ship_owned else "Korvet ve 24 top kaybedildi", 24, WHITE)
	_text(680, 198, "Çapa takılı" if plan.anchor_owned else "Çapa kayıp", 24, MINT if plan.anchor_owned else ALERT, 274)
	draw_rect(Rect2(64, 242, 892, 54), Color("#193845"))
	_text(84, 278, "DEPO", 18, MUTED)
	var headings := ["ÖNCE", "YÜKLENEN", "DÖNEN", "ŞİMDİ", "NET"]
	for i in headings.size():
		_text(278 + 134 * i, 278, headings[i], 18, MUTED, 134)
	var y := 329
	for kind in Manifest.ROUNDS + [&"salt", &"tea", &"wood", &"cloth", &"rope"]:
		var before: int = plan.before.get(kind, 0)
		var after: int = plan.stock.get(kind, 0)
		var loaded: int = plan.loaded.get(kind, 0)
		var net := after - before
		_text(84, y, NAMES.get(kind, AMMO_NAMES.get(kind)), 23, WHITE)
		var numbers := [before, loaded, net + loaded, after]
		for i in numbers.size():
			_text(278 + 134 * i, y, str(numbers[i]), 23, WHITE if i == 3 else MUTED, 134)
		_text(814, y, "%+d" % net if net else "—", 24, MINT if net > 0 else ALERT if net < 0 else MUTED, 134)
		draw_line(Vector2(64, y + 19), Vector2(956, y + 19), EDGE)
		y += 46
	_text(66, 757, "Güvenli depo güncellendi." if plan.ship_owned else "Depoda kalan yük korundu.", 23, WHITE)
	_text(66, 790, "Net değişim sefer öncesine göre hesaplandı.", 18, MUTED)
