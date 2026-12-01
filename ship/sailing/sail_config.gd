class_name SailConfig
extends Resource
## One selectable sail configuration (key 1-6) for a specific rig: per-sail deployment and target yard angle.
## Angles follow SailDef.trim_transform (right-handed about +Y, positive turns an aft-facing sheet toward starboard).

@export_range(1, 6) var key := 4
@export var label := ""
@export var ideal_bearing_deg := 0.0 ## wind bearing relative to bow, 0 ahead, positive starboard
@export_range(0.0, 1.0) var peak_thrust := 0.0 ## fraction of full peak thrust at the ideal bearing
@export var sail_ids: PackedStringArray = []
@export var deployed: PackedByteArray = [] ## parallel to sail_ids; 1 = set, 0 = furled
@export var angles_deg: PackedFloat32Array = [] ## parallel to sail_ids; target yard angle


func index_of(sail_id: StringName) -> int:
	return sail_ids.find(String(sail_id))


func is_deployed(sail_id: StringName) -> bool:
	var i := index_of(sail_id)
	return i >= 0 and deployed[i] != 0


func angle_rad(sail_id: StringName) -> float:
	var i := index_of(sail_id)
	return deg_to_rad(angles_deg[i]) if i >= 0 else 0.0
