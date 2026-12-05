extends RefCounted
## Integer-grid templates. The renderer scales X and Z by the level's cell spacing.

const OUTER := 128
const INNER := 64


static func build(ring: bool) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	if ring:
		# Four rotated rectangles tile the square annulus. Each rectangle's
		# first row contains one complete side of the hole.
		var right := Vector3.RIGHT
		var outward := Vector3.BACK
		for side in range(4):
			_append_grid(vertices, indices, right, outward, true)
			var next_right := outward
			outward = -right
			right = next_right
	else:
		_append_grid(vertices, indices, Vector3.RIGHT, Vector3.BACK, false)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _append_grid(vertices: PackedVector3Array, indices: PackedInt32Array,
		right: Vector3, outward: Vector3, ring: bool) -> void:
	var x_end := INNER if ring else OUTER
	var z_start := INNER if ring else -OUTER
	var base := vertices.size()
	var stride := OUTER + x_end + 1
	for z in range(z_start, OUTER + 1):
		for x in range(-OUTER, x_end + 1):
			vertices.append(right * x + outward * z)

	for z in range(z_start, OUTER):
		for x in range(-OUTER, x_end):
			var a := base + (z - z_start) * stride + x + OUTER
			var b := a + 1
			var c := a + stride
			var d := c + 1
			if ring and z == INNER and x >= -INNER:
				# A coarse edge spans two fine edges. Give its midpoint its own
				# displaced vertex so the two triangulations share both segments.
				var mid := vertices.size()
				vertices.append((vertices[a] + vertices[b]) * 0.5)
				indices.append_array(PackedInt32Array([a, mid, c, mid, b, c]))
			else:
				indices.append_array(PackedInt32Array([a, b, c]))
			indices.append_array(PackedInt32Array([b, d, c]))
