extends Node3D
## A non-colliding piece of the deck. Follow the sea at a fixed horizontal position.

const WOOD := preload("res://assets/ships/tier2_brig/tier2_brig_Tex_Mat_DeckPlanks_Diff.png")
const COLORS := {&"wood": Color("#efad51"), &"cloth": Color("#58c8b8"), &"rope": Color("#f0e0b4"), &"salt": Color("#d3ebfc"), &"tea": Color("#92cb77")}
var key: String
var crates: Dictionary = {}
var _models: Dictionary[String, Node3D] = {}
var _at: Vector2
var _height: Callable


func setup(point: Vector3, sample: Callable) -> void:
	_at = Vector2(point.x, point.z)
	_height = sample
	hide()
	_float_on_water()
	var oak := _material(Color("#aa704d"), true)
	var iron := _material(Color("#343237"))
	for i in 8:
		var z := (i - 3.5) * 0.74
		var length := 8.5 - absf(z) * 0.65 + sin(i * 4.7)
		_box(self, Vector3(0.4 * sin(i), 0, z), Vector3(length, 0.54, 0.72), oak)
	for x in [-2.6, 2.6]:
		_box(self, Vector3(x, 0.22, 0), Vector3(0.3, 0.42, 5.8), iron)
	for i in 5:
		var angle := 1.25 * i
		var plank := _box(self, Vector3(cos(angle) * 5.3, 0, sin(angle) * 4.1), Vector3(2.2, 0.3, 0.35), oak)
		plank.rotation.y = angle * 0.6
	# Broken mast with a pair of iron collars and a red pennant.
	var mast := Node3D.new()
	add_child(mast)
	mast.position = Vector3(-2.6, 0.25, -1.6)
	mast.rotation.z = 0.33
	_box(mast, Vector3(0, 2.1, 0), Vector3(0.38, 4.2, 0.38), oak)
	for y in [0.7, 2.8]:
		_box(mast, Vector3(0, y, 0), Vector3(0.48, 0.22, 0.48), iron)
	var red := _material(Color("#ed583e"))
	for i in 4:
		_box(mast, Vector3(-0.4 - i * 0.47, 3.65, 0.15 * sin(i * 1.6)),
				Vector3(0.5, 1.1 - i * 0.22, 0.09), red)
	var index := 0
	for id in crates:
		_build_crate(id, index, iron)
		index += 1


func _build_crate(id: String, index: int, iron: Material) -> void:
	var crate := Node3D.new()
	add_child(crate)
	_models[id] = crate
	var spots := [Vector3(-1.33, 0.95, 0.78), Vector3(1.35, 0.95, 0.95), Vector3(0.55, 0.95, -1.08)]
	crate.position = spots[index % spots.size()] + Vector3.UP * floorf(index / 3.0) * 1.55
	crate.rotation.y = [-0.14, 0.18, -0.05][index % 3]
	var band := _material(COLORS.get(crates[id].kind, Color.WHITE))
	_box(crate, Vector3.ZERO, Vector3(2.1, 1.42, 1.5), _material(Color("#e4a85f"), true))
	for x in [-0.72, 0.72]:
		_box(crate, Vector3(x, 0, 0), Vector3(0.19, 1.5, 1.58), iron)
	_box(crate, Vector3(0, 0.43, 0), Vector3(2.16, 0.12, 1.55), iron)
	_box(crate, Vector3.ZERO, Vector3(0.46, 1.52, 1.6), band)


func remove_crate(id: String) -> void:
	if _models.has(id):
		_models[id].hide()
		_models[id].queue_free()
		_models.erase(id)


func _material(color: Color, wood := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if wood:
		material.albedo_texture = WOOD
	return material


func _box(parent: Node3D, center: Vector3, dimensions: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	box.material = material
	part.mesh = box
	part.position = center
	parent.add_child(part)
	return part


func _physics_process(_delta: float) -> void:
	if visible:
		_float_on_water()


func _float_on_water() -> void:
	var y: float = _height.call(_at)
	var across := Vector3(4.0, _height.call(_at + Vector2(2, 0)) - _height.call(_at - Vector2(2, 0)), 0)
	var along := Vector3(0, _height.call(_at + Vector2(0, 2)) - _height.call(_at - Vector2(0, 2)), 4.0)
	var up := along.cross(across).normalized()
	global_transform = Transform3D(Basis(across.normalized(), up, across.normalized().cross(up)), Vector3(_at.x, y, _at.y))
