class_name SailConfigSet
extends Resource
## The six configurations for one rig. Angles live in the .tres, never in shared scripts.

@export var configs: Array[SailConfig] = []
@export var default_key := 4


func get_config(key: int) -> SailConfig:
	for c in configs:
		if c.key == key:
			return c
	return null


## Returns problems (empty when valid) against `rig`: all keys 1-6 present, ids known, array sizes, default exists.
func validate(rig: SailRig) -> PackedStringArray:
	var errs := PackedStringArray()
	for k in range(1, 7):
		var c := get_config(k)
		if c == null:
			errs.append("missing key %d" % k)
			continue
		if c.sail_ids.size() != rig.sails.size() or c.deployed.size() != c.sail_ids.size() or c.angles_deg.size() != c.sail_ids.size():
			errs.append("key %d array size mismatch" % k)
			continue
		for id in c.sail_ids:
			if rig.get_sail(StringName(id)) == null:
				errs.append("key %d unknown sail %s" % [k, id])
	if get_config(default_key) == null:
		errs.append("default key missing")
	return errs
