extends Control

const Port := preload("res://voyage/fener_port.gd")
const State := AnchorController.State
const GOLD := Color("#ffd382")
const TEAL := Color("#79f0d4")
const TEXT := Color("#e1ebed")
const INK := Color("#091c26ed")
@onready var port: Port = $"../.."


func _process(_delta: float) -> void:
	visible = port.battle != null and port.battle.player_hull.afloat()
	if visible:
		queue_redraw()


func _draw() -> void:
	if port.battle == null or not port.battle.player_hull.afloat():
		return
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
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	_line(30, heading, tint)
	_line(30, location, TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	_line(61, hint, TEXT)
	draw_rect(Rect2(18, 76, size.x - 36, 6), Color("#324752"))
	draw_rect(Rect2(18, 76, (size.x - 36) * filled, 6), tint)
	_line(112, detail, Color("#aac5cc"))


func _line(y: float, caption: String, tint: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(get_theme_default_font(), Vector2(18, y), caption, align, size.x - 36, 16, tint)
