class_name RudderRig
extends Resource
## Asset-specific rudder description: which bone is the rudder and how it turns.

@export var skeleton_path := NodePath()
@export var rudder_bone := ""
@export var hinge_axis := Vector3.UP ## ship-local axis the rudder rotates about (pivot = bone origin)
@export var angle_sign := 1.0 ## +1 if a positive (starboard) angle is a positive rotation about hinge_axis
@export var blade_top_y := 2.0 ## ship-local Y of the blade's upper edge
@export var blade_bottom_y := -1.0 ## ship-local Y of the blade's lower edge (full-draft extent)
