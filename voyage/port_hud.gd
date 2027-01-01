extends Control

const ChainCut := preload("res://voyage/chain_cut.gd")
const Strait := preload("res://voyage/strait.gd")
const BLUE := Color("#92ccff")
const Port := preload("res://voyage/fener_port.gd")
const State := AnchorController.State
const GOLD := Color("#ffd382")
const TEAL := Color("#79f0d4")
const TEXT := Color("#e1ebed")
const INK := Color("#091c26ed")
var chain_cut: ChainCut
var strait: Strait
@onready var port: Port = $"../.."


func _process(_delta: float) -> void:
	visible = port.battle != null and port.battle.player_hull.afloat()
	if visible:
		queue_redraw()


func _draw() -> void:
	if port.battle == null or not port.battle.player_hull.afloat():
		return
	if chain_cut != null and chain_cut.available() and not port.requested and not strait.requested:
		_draw_warning()
	if strait != null and (strait.inside or strait.requested):
		_draw_strait()
		return
	if strait != null and not port.requested:
		var offset := strait.global_position - port.battle.player.global_position
		var gate := Vector2(offset.x, offset.z)
		var course := posmod(roundi(rad_to_deg(atan2(gate.x, -gate.y))), 360)
		draw_rect(Rect2(0, 144, size.x, 80), INK)
		_line(174, "AÇIK DENİZ", BLUE)
		_line(174, "%03d°   ·   %d m" % [course, roundi(gate.length())], TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		if strait.reset_notice > 0:
			_line(202, "Geçitten çıktın    ·    Süre sıfırlandı", GOLD)
		else:
			_line(202, "Mavi geçit    ·    20 sn batıya seyret", TEXT)
	var delta := port.offset_to(port.bay)
	var bearing := posmod(roundi(rad_to_deg(atan2(delta.x, -delta.y))), 360)
	var tint := GOLD if port.elapsed > 0 else TEAL
	var filled := port.elapsed / Port.DURATION
	var heading := "FENER LİMANI"
	var location := "%03d°   ·   %d m" % [bearing, roundi(delta.length())]
	var hint := "Turkuaz şamandıralara ilerle"
	var detail := "Koyda 30 sn demirde kal"
	var anchor := port.battle.player.anchor_controller
	if port.requested:
		heading = "ÇIKIŞ BAŞARILI"
		hint = "Fener Limanı    ·    30 sn"
		detail = "Çıkış isteği gönderildi"
		location = ""
		filled = 1
	elif port.trading or port.at_trade:
		heading = "TİCARET İSKELESİ"
		hint = "Burada çıkış yapılamaz"
		detail = "Fener Limanı    ·    " + location
		location = ""
		tint = GOLD
	elif anchor == null or anchor.state == State.LOST:
		hint = "Çapa yok    ·    Açık denize yönel"
		detail = "Mavi işaretleri takip et"
	elif port.inside:
		location = "KOY İÇİ"
		if port.elapsed > 0:
			hint = "Fener yanıyor    ·    %.1f sn kaldı" % (ceilf((Port.DURATION - port.elapsed) * 10.0) / 10.0)
			detail = "İşaretin diğer gemilerden görülüyor"
		elif not anchor.sails_furled():
			hint = "S    Yelkenleri topla"
		elif anchor.state == State.STOWED:
			hint = "X    Demir at"
		elif anchor.state == State.RETRIEVING:
			hint = "Çapa toplanıyor"
		else:
			hint = "Çapanın tutmasını bekle"
	_card(heading, location, hint, detail, tint, filled)


func _draw_warning() -> void:
	var danger := Color("#ff9e78")
	var y := 148 if strait.inside else 236
	var height := 125 if chain_cut.holding else 52
	draw_rect(Rect2(0, y, size.x, height), INK)
	draw_rect(Rect2(0, y, 4, height), danger)
	if not chain_cut.holding:
		_line(y + 32, "C    Zinciri kes    ·    2 sn basılı tut", danger)
		return
	_line(y + 27, "ZİNCİRİ KES    ·    ÇAPA KAYBOLUR", danger)
	_line(y + 55, "Açık deniz    ·    270° batıya 20 sn", BLUE)
	_line(y + 82, "Vazgeçmek için C’yi bırak", TEXT)
	draw_rect(Rect2(18, y + 100, size.x - 36, 7), Color("#324752"))
	draw_rect(Rect2(18, y + 100, (size.x - 36) * chain_cut.elapsed / ChainCut.HOLD_SECONDS, 7), danger)


func _draw_strait() -> void:
	if strait.requested:
		_card("ÇIKIŞ BAŞARILI", "", "Açık deniz    ·    20 sn", "Çıkış isteği gönderildi", BLUE, 1.0)
		return
	var remaining := ceilf((Strait.DURATION - strait.elapsed) * 10.0) / 10.0
	var hint := "Batı    ·    270°    ·    %.1f m/s" % strait.speed
	var tint := BLUE
	if strait.speed < Strait.MIN_SPEED:
		hint = "Ters yön    ·    Sayaç durdu" if strait.speed <= -Strait.MIN_SPEED else "Batıya hızlan    ·    Sayaç durdu"
		tint = GOLD
	var correction := roundi(strait.course_error)
	var detail := "Batıya doğru seyret    ·    270°"
	if correction != 0:
		var turn := "Sancağa" if correction > 0 else "İskeleye"
		detail = "%s %d°    ·    Hedef 270°" % [turn, absi(correction)]
	_card("AÇIK DENİZ", "%.1f sn kaldı" % remaining, hint, detail, tint, strait.elapsed / Strait.DURATION)


func _card(heading: String, location: String, hint: String, detail: String, tint: Color, filled: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	_line(30, heading, tint)
	_line(30, location, TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	_line(61, hint, TEXT)
	draw_rect(Rect2(18, 76, size.x - 36, 6), Color("#324752"))
	draw_rect(Rect2(18, 76, (size.x - 36) * filled, 6), tint)
	_line(112, detail, Color("#aac5cc"))


func _line(y: float, caption: String, tint: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(get_theme_default_font(), Vector2(18, y), caption, align, size.x - 36, 16, tint)
