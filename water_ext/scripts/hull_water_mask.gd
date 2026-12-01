extends Node3D

## Transform the unit cube to the baked hull bounds. At each local (Z,Y)
## texel, R and G hold the minimum and maximum interior X in unit coordinates.
@export var sections: Image

func _enter_tree() -> void:
	add_to_group(&"hull_water_masks")
