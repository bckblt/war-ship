extends MeshInstance3D

@export var ship_path: NodePath = NodePath("../ShipBody")
@export var ocean_path: NodePath = NodePath("../OceanSurface")
@export var sphere_radius := 0.28
@export var ship_relative_xz := Vector2(4.0, 4.0)
var ship: Node3D
var ocean: OceanClipmap

func _ready() -> void:
	ship = get_node_or_null(ship_path) as Node3D
	ocean = get_node_or_null(ocean_path) as OceanClipmap
	var sphere := SphereMesh.new()
	sphere.radius = sphere_radius
	sphere.height = sphere_radius * 2.0
	sphere.radial_segments = 24
	sphere.rings = 12
	mesh = sphere
	var marker_material := StandardMaterial3D.new()
	marker_material.albedo_color = Color(1.0, 0.24, 0.045)
	marker_material.emission_enabled = true
	marker_material.emission = Color(1.0, 0.13, 0.015)
	marker_material.emission_energy_multiplier = 1.8
	material_override = marker_material
	set_process(true)

func _process(_delta: float) -> void:
	if ship == null:
		ship = get_node_or_null(ship_path) as Node3D
	if ship == null or ocean == null:
		return
	var world_xz := Vector2(ship.global_position.x, ship.global_position.z) + ship_relative_xz
	var shader_time := ocean.ocean_time
	var displacement_y := OceanHeight.get_height(world_xz, shader_time)
	var base_y := ocean.global_position.y
	global_position = Vector3(world_xz.x, base_y + displacement_y + sphere_radius, world_xz.y)
