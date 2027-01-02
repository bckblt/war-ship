extends RefCounted
## Runtime state owned by one ship. Source IDs are stable (e.g. &"helm_upgrade").
## set_source replaces that source's entire contribution; {} removes it.
signal changed

const CHANNELS := [&"sail_duration", &"rudder_acceleration", &"turning", &"anchor_duration", &"thrust"]
var _sources := {}
var _factors := {}
var _base: ShipPhysicsConfig
var _sail_condition: float
var _hull_health: float

func _init(base: ShipPhysicsConfig) -> void:
	_base = base
	_sail_condition = clampf(base.sail_condition, 0.0, 1.0)
	_hull_health = clampf(base.hull_health, 0.0, 1.0)

func set_source(id: StringName, factors: Dictionary) -> bool:
	if id.is_empty():
		return false
	for key in factors:
		var value = factors[key]
		if key not in CHANNELS or typeof(value) not in [TYPE_FLOAT, TYPE_INT]:
			return false
		if not is_finite(value) or value < 0.0:
			return false
	var sources := _sources.duplicate()
	if factors.is_empty():
		sources.erase(id)
	else:
		sources[id] = factors.duplicate()
	var totals := {}
	for source: Dictionary in sources.values():
		for key in source:
			var product := float(totals.get(key, 1.0)) * float(source[key])
			if not is_finite(product):
				return false
			totals[key] = product
	_sources = sources
	if totals != _factors:
		_factors = totals
		changed.emit()
	return true

## Absolute remaining condition, 0..1. Repairs and repeated snapshots are idempotent.
func set_condition(sails: float, hull: float) -> bool:
	if not is_finite(sails) or not is_finite(hull):
		return false
	sails = clampf(sails, 0.0, 1.0)
	hull = clampf(hull, 0.0, 1.0)
	if sails != _sail_condition or hull != _hull_health:
		_sail_condition = sails
		_hull_health = hull
		changed.emit()
	return true

func sail_condition() -> float:
	return _sail_condition

func set_sail_condition(condition: float) -> bool:
	return set_condition(condition, _hull_health)

func hull_response() -> float:
	if _hull_health >= _base.hull_critical_threshold:
		return 1.0
	return _hull_health / _base.hull_critical_threshold

func thrust_scale() -> float:
	return _base.thrust_multiplier * _factors.get(&"thrust", 1.0) * _sail_condition * hull_response()

func turning_coefficient() -> float:
	return _base.rudder_normal_coefficient * _base.maneuverability_multiplier * _factors.get(&"turning", 1.0) * hull_response()

func rudder_acceleration() -> float:
	return _base.rudder_acceleration_deg * _base.acceleration_multiplier * _factors.get(&"rudder_acceleration", 1.0)

func sail_duration() -> float:
	return _base.effective_transition_time() * _factors.get(&"sail_duration", 1.0)

func anchor_duration() -> float:
	return _base.effective_anchor_retrieval_time() * _factors.get(&"anchor_duration", 1.0)
