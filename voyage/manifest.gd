extends RefCounted
## Only the draft changes at the pier. At sea the hull and the cannon own all loaded items.

const Battle := preload("res://combat/combat_test.gd")
enum Mode { PVE, PVPVE }
const MAGAZINE := 72
const SPACE := {&"salt": 1, &"tea": 2}
const STEP := {&"iron": 12, &"salt": 1, &"tea": 1}
const EMPTY := {&"iron": 0, &"salt": 0, &"tea": 0}

var stock := {&"iron": 96, &"salt": 8, &"tea": 4}
var draft := {&"iron": 36, &"salt": 1, &"tea": 0}
var mode := Mode.PVE
var raid_id := 0
var anchor_owned := true
var capacity := Battle.Salvage.DEFAULT_CAPACITY


func repair_anchor() -> bool:
	if raid_id != 0 or anchor_owned:
		return false
	anchor_owned = true
	return true


func cancel() -> void:
	if raid_id == 0:
		draft = EMPTY.duplicate()


func adjust(kind: StringName, direction: int) -> void:
	if raid_id != 0 or not STEP.has(kind):
		return
	var maximum: int = mini(stock[kind], MAGAZINE) if kind == &"iron" else stock[kind]
	draft[kind] = clampi(draft[kind] + direction * STEP[kind], 0, maximum)


func used() -> int:
	var total := 0
	for kind in SPACE:
		total += draft[kind] * SPACE[kind]
	return total


func problem() -> String:
	if raid_id != 0:
		return "Sefer zaten başladı."
	if mode != Mode.PVE:
		return "Bu demoda yalnız PvE açık."
	if draft.size() != STEP.size():
		return "Geçersiz yük listesi."
	for kind in STEP:
		var count = draft.get(kind)
		if typeof(count) != TYPE_INT or count < 0 or count > stock[kind] or count % STEP[kind] != 0:
			return "Seçilen miktar geçersiz. Depoyu kontrol et."
	if draft.iron > MAGAZINE:
		return "Cephanelik kapasitesi aşıldı."
	if used() > capacity:
		return "Ambar kapasitesi aşıldı. %d yer boşalt." % (used() - capacity)
	return ""


func embark(battle: Battle) -> bool:
	# Commit only when the scene is ready. Failed loads never debit the warehouse.
	if not problem().is_empty() or not is_instance_valid(battle) or not battle.is_node_ready():
		return false
	var cannon := battle.get_node_or_null("Cannon")
	if cannon == null or battle.player_hull == null or not battle.player_hull.afloat():
		return false
	var hold := battle.salvage
	if hold == null or hold.captain != battle.player_hull or not hold.captain.cargo.is_empty():
		return false
	if hold.capacity != capacity:
		return false
	# Use the same raid ID as the P07 loss event and P08 crates.
	var anchor := battle.player.anchor_controller
	if not anchor_owned:
		anchor.start_without_anchor()
	anchor.state_changed.connect(_anchor_changed)
	raid_id = battle.combat.get_instance_id()
	for kind in SPACE:
		for index in draft[kind]:
			var id := "%d/%s/%s/%d" % [raid_id, hold.captain.ship_id, kind, index]
			hold.captain.cargo[id] = {"kind": kind, "units": 1, "space": SPACE[kind]}
	cannon.ammunition = draft.iron
	for kind in STEP:
		stock[kind] -= draft[kind]
	draft = EMPTY.duplicate()
	return true


func _anchor_changed(state: int) -> void:
	if state == AnchorController.State.LOST:
		anchor_owned = false
