extends Node
## One job belongs to one captain for the lifetime of this encounter.
const Battle := preload("res://combat/hull_combat.gd")
enum Part { NONE, HULL, SAILS }
const HULL_SECONDS := 5.0
const SAIL_SECONDS := 4.0
const HULL_GAIN := 0.25
const SAIL_GAIN := 0.60

@export_range(0.01, 0.99, 0.01) var hull_limit := 0.70
var captain: Battle.Hull
var active := Part.NONE
var elapsed := 0.0
var notice := ""
var _notice_left := 0.0
var _closed := false


func setup(hull: Battle.Hull) -> void:
	captain = hull


func close() -> void:
	_closed = true
	active = Part.NONE
	elapsed = 0.0
	notice = ""
	set_physics_process(false)


func ceiling_hp() -> int:
	return clampi(floori(captain.maximum * hull_limit), 0, captain.maximum - 1)


func duration(part: Part) -> float:
	return HULL_SECONDS if part == Part.HULL else SAIL_SECONDS


func material(part: Part) -> StringName:
	return &"wood" if part == Part.HULL else &"cloth"


func amount(kind: StringName) -> int:
	var count := 0
	for crate in captain.cargo.values():
		if crate.kind == kind:
			count += crate.units
	return count


func supplied(part: Part) -> bool:
	return part != Part.NONE and amount(material(part)) > 0 and amount(&"rope") > 0


func _needed(part: Part) -> bool:
	if part == Part.HULL:
		return captain.health < ceiling_hp()
	return part == Part.SAILS and not is_equal_approx(captain.sail_condition(), 1.0)


func next_part() -> Part:
	# Prefer a critical hull, then sails. Skip jobs without supplies when possible.
	var first := Part.HULL if captain.heavy_damage() else Part.SAILS
	var second := Part.SAILS if first == Part.HULL else Part.HULL
	if not _needed(first):
		return second if _needed(second) else Part.NONE
	if not supplied(first) and _needed(second) and supplied(second):
		return second
	return first


func _tell(message: String) -> void:
	notice = message
	_notice_left = 2.5


func start() -> bool:
	if _closed or active != Part.NONE or not captain.afloat():
		return false
	var part := next_part()
	if part == Part.NONE:
		_tell("Gövde için limana dön" if captain.health < captain.maximum else "Onarım gerekmiyor")
		return false
	if not supplied(part):
		_tell("Ambarda malzeme eksik")
		return false
	active = part
	elapsed = 0.0
	notice = ""
	return true


func _physics_process(delta: float) -> void:
	if _notice_left > 0.0:
		_notice_left -= delta
		if _notice_left <= 0.0:
			notice = ""
	if active == Part.NONE:
		return
	if not captain.afloat() or not is_instance_valid(captain.body):
		close()
		return
	elapsed += delta
	if elapsed + 0.000001 < duration(active):
		return
	_finish()
	active = Part.NONE
	elapsed = 0.0


func _finish() -> void:
	# Revalidate both costs before spending anything. No yields or signals between
	# the two debits and the state change. Keep partial loot in its original crate.
	if not _needed(active) or not supplied(active):
		_tell("Onarım iptal edildi")
		return
	_take_one(material(active))
	_take_one(&"rope")
	if active == Part.HULL:
		var gain := maxi(1, roundi(captain.maximum * HULL_GAIN))
		captain.health = mini(ceiling_hp(), captain.health + gain)
		_tell("Gövde onarıldı  ·  %d / %d" % [captain.health, captain.maximum])
	else:
		var restored := captain.sail_condition() + SAIL_GAIN
		# Repeated 5% hits leave a tiny rounding error that can keep the damage HUD visible.
		captain.set_sail_condition(1.0 if is_equal_approx(restored, 1.0) else minf(1.0, restored))
		_tell("Yelken onarıldı  ·  %%%d" % roundi(captain.sail_condition() * 100))


func _take_one(kind: StringName) -> void:
	for id in captain.cargo.keys():
		var crate: Dictionary = captain.cargo[id]
		if crate.kind == kind and crate.units > 0:
			crate.units -= 1
			if crate.units == 0:
				captain.cargo.erase(id)
			return
