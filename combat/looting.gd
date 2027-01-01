extends Node
## One F press reserves the selection, never the cargo. Salvage commits the whole crate.

const Salvage := preload("res://combat/salvage.gd")
const Wreck := preload("res://combat/wreck.gd")
const State := AnchorController.State
enum Block { NONE, SUNK, UNAVAILABLE, DISTANCE, SAILS, ANCHOR, DROPPING, RETRIEVING, SPACE, LOST }

@export_range(1.0, 100.0, 0.5, "suffix:m") var range_m := 26.0
@export_range(0.1, 30.0, 0.1, "suffix:s") var transfer_seconds := 3.0
var focus: Wreck
var selected_id := ""
var active := false
var elapsed := 0.0
var notice := ""
var _notice_left := 0.0
var _anchor: AnchorController
var _salvage: Salvage


func setup(salvage: Salvage, anchor: AnchorController) -> void:
	_salvage = salvage
	_anchor = anchor
	_anchor.state_changed.connect(_on_anchor_changed)


func distance_to(wreck: Wreck) -> float:
	var offset := wreck.global_position - _salvage.captain.body.global_position
	return Vector2(offset.x, offset.z).length()


func _find_wreck() -> void:
	var nearest: Wreck
	var nearest_distance := INF
	var usable: Wreck
	var best_distance := INF
	var best_id := ""
	for wreck in _salvage.wrecks.values():
		if not is_instance_valid(wreck) or wreck.is_queued_for_deletion() or not wreck.visible or wreck.crates.is_empty():
			continue
		var distance := distance_to(wreck)
		if distance < nearest_distance:
			nearest = wreck
			nearest_distance = distance
		if distance > range_m or distance >= best_distance:
			continue
		for id in wreck.crates:
			if _salvage.can_transfer(wreck, id):
				usable = wreck
				best_id = id
				best_distance = distance
				break
	# Still show approach instructions or the capacity warning if nothing fits within reach.
	var target := usable if usable != null else nearest
	if target == null:
		selected_id = ""
	elif target != focus or not target.crates.has(selected_id):
		selected_id = best_id if usable != null else target.crates.keys()[0]
	focus = target


func cycle(direction: int) -> void:
	if active or not _salvage.captain.afloat() or not is_instance_valid(focus):
		return
	var ids := focus.crates.keys()
	if ids.size() > 1 and distance_to(focus) <= range_m:
		selected_id = ids[posmod(ids.find(selected_id) + direction, ids.size())]
		notice = ""


func blocker() -> Block:
	if not _salvage.captain.afloat():
		return Block.SUNK
	if not is_instance_valid(focus) or not focus.crates.has(selected_id):
		return Block.UNAVAILABLE
	if distance_to(focus) > range_m:
		return Block.DISTANCE
	if _anchor.state == State.LOST:
		return Block.LOST
	if not _anchor.sails_furled():
		return Block.SAILS
	if _anchor.state != State.HOLDING:
		match _anchor.state:
			State.RELEASING, State.DESCENDING: return Block.DROPPING
			State.RETRIEVING: return Block.RETRIEVING
			_: return Block.ANCHOR
	if not _salvage.can_transfer(focus, selected_id):
		if _salvage.used() + focus.crates[selected_id].space > _salvage.capacity:
			return Block.SPACE
		return Block.UNAVAILABLE
	return Block.NONE


func start() -> void:
	if active or blocker() != Block.NONE:
		return
	notice = ""
	active = true
	elapsed = 0.0


func _on_anchor_changed(state: int) -> void:
	if active and state != State.HOLDING:
		_stop("Aktarım iptal edildi")


func _stop(message: String) -> void:
	active = false
	elapsed = 0.0
	notice = message
	_notice_left = 2.0


func _physics_process(delta: float) -> void:
	if _notice_left > 0:
		_notice_left -= delta
		if _notice_left <= 0:
			notice = ""
	if not _salvage.captain.afloat():
		active = false
		elapsed = 0.0
		focus = null
		selected_id = ""
		return
	# Never retarget an active transfer, even if a closer wreck appears.
	if active:
		if blocker() != Block.NONE:
			_stop("Aktarım iptal edildi")
		else:
			elapsed += delta
			if elapsed + 0.000001 < transfer_seconds:
				return
			if _salvage.transfer(focus, selected_id):
				var crate: Dictionary = _salvage.captain.cargo[selected_id]
				_stop("%d %s ambara alındı" % [crate.units, Salvage.NAMES[crate.kind].to_lower()])
			else:
				_stop("Aktarım iptal edildi")
	_find_wreck()
