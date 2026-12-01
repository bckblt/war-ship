class_name SailPivots
extends Node3D
## Builds one empty Node3D pivot per sail under this node (parent must be ShipBody). No meshes, no animation.

@export var rig: SailRig


func _ready() -> void:
	if rig == null:
		var owner_rig: Variant = get_parent().get("sail_rig") if get_parent() != null else null
		rig = owner_rig as SailRig
	if rig == null:
		return
	for s in rig.sails:
		var p := Node3D.new()
		p.name = "Pivot_%s" % s.id
		p.position = s.pivot
		add_child(p)
