class_name SailGroupDef
extends Resource
## A mast (or spar) carrying one or more sails.

@export var id := &""
@export var sail_ids: PackedStringArray = []
@export var mast_axis_xz := Vector2.ZERO
@export var base_y := 0.0
@export var top_y := 0.0
