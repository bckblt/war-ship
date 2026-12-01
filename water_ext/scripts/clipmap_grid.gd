@tool
extends MeshInstance3D

@export_range(4.0, 2048.0, 0.5, "suffix:m") var center_width := 96.0:
	set(value):
		center_width = maxf(value, 4.0)
		_queue_rebuild()
@export_range(4, 192, 4) var center_cells := 192:
	set(value):
		center_cells = clampi(snappedi(value, 4), 4, 192)
		_queue_rebuild()
@export_range(0, 4) var ring_count := 4:
	set(value):
		ring_count = clampi(value, 0, 4)
		_queue_rebuild()

var _pending := false

# The mesh is generated on load; only its dimensions belong in the scene.
func _validate_property(property: Dictionary) -> void:
	if property.name == "mesh":
		property.usage = property.usage & ~PROPERTY_USAGE_STORAGE

func _ready() -> void:
	_rebuild()

func _queue_rebuild() -> void:
	if is_node_ready() and not _pending:
		_pending = true
		_rebuild.call_deferred()

func snap_spacing() -> float:
	return center_width / center_cells * (1 << ring_count)

# Use integer fine-grid coordinates as vertex keys across every LOD.
class Grid:
	var spacing: float
	var ids: Dictionary[Vector2i, int] = {}
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()

	func vertex(p: Vector2i) -> int:
		if ids.has(p):
			return ids[p]
		var id := vertices.size()
		ids[p] = id
		vertices.append(Vector3(p.x * spacing, 0, p.y * spacing))
		return id

	func triangle(a: int, b: int, c: int) -> void:
		indices.append(a)
		indices.append(b)
		indices.append(c)

	func cell(p: Vector2i, step: int, inner: int) -> void:
		var q := p + Vector2i(step, step)
		var corners := [p, Vector2i(q.x, p.y), q, Vector2i(p.x, q.y)]
		var edge := -1
		if inner > 0:
			if p.x >= -inner and q.x <= inner:
				if p.y == inner: edge = 0
				elif q.y == -inner: edge = 2
			elif p.y >= -inner and q.y <= inner:
				if q.x == -inner: edge = 1
				elif p.x == inner: edge = 3
		# Rotate the quad so its first edge faces the finer ring. Split that
		# edge at the fine grid's existing midpoint to avoid a T-junction.
		var first := maxi(edge, 0)
		var a := vertex(corners[first])
		var b := vertex(corners[(first + 1) % 4])
		var c := vertex(corners[(first + 2) % 4])
		var d := vertex(corners[(first + 3) % 4])
		if edge >= 0:
			var mid := vertex((corners[first] + corners[(first + 1) % 4]) / 2)
			triangle(a, mid, c)
			triangle(mid, b, c)
		else:
			triangle(a, b, c)
		triangle(a, c, d)

func _rebuild() -> void:
	_pending = false
	var grid := Grid.new()
	grid.spacing = center_width / center_cells
	for level in range(ring_count + 1):
		var step := 1 << level
		var outer := (center_cells >> 1) * step
		var inner := outer >> 1 if level > 0 else 0
		for z in range(-outer, outer, step):
			for x in range(-outer, outer, step):
				if x >= -inner and x < inner and z >= -inner and z < inner:
					continue
				grid.cell(Vector2i(x, z), step, inner)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = grid.vertices
	arrays[Mesh.ARRAY_INDEX] = grid.indices
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = surface
