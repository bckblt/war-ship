class_name SailRig
extends Resource
## Asset-specific sail layout: any number of sails and groups.

@export var asset_name := ""
@export var skeleton_path := NodePath("") ## relative to the ship root
@export var groups: Array[SailGroupDef] = []
@export var sails: Array[SailDef] = []


func get_sail(id: StringName) -> SailDef:
	for s in sails:
		if s.id == id:
			return s
	return null


func total_area() -> float:
	var a := 0.0
	for s in sails:
		a += s.area
	return a

@export_group("Visual cloth")
## Each row stores normalized sheet coordinates (RG) and free-cloth weight (B), indexed by surface vertex ID.
@export var cloth_map: Texture2D
@export var cloth_material_name: StringName
## Maximum displacement as a fraction of measured sail height.
@export_range(0.0, 0.3) var billow_fraction := 0.13
@export_range(0.0, 0.15) var flutter_fraction := 0.065
