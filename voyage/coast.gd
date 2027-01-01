extends Node3D
## World-space shorelines, traffic marks and wave-following buoys.

const Strait := preload("res://voyage/strait.gd")
const BLUE := Color("#77baff")
const TOWER := Vector3(43, 3.3, 0)
const GOLD := Color("#ffbc52")
const MINT := Color("#5ce6d7")
const IRON := Color("#263944")
const WOOD := Color("#915f37")
const IVORY := Color("#f9e8bb")
const RED := Color("#ba392e")
const PINE := Color("#205149")
var beacon: Node3D
var _beam: Node3D
var _phase := 0.0
var _height: Callable
var _arrows: Array[Node3D] = []
var _rings: Array[Dictionary] = []
var _materials := {}
var _rng := RandomNumberGenerator.new()


func build(bay: Area3D, trade: Area3D, height: Callable) -> void:
	_height = height
	_rng.seed = 41011
	# Keep the western approach clear for the Corvette's port turn.
	_shore(Vector3(47, 0, -4), Vector2(14, 31))
	_shore(Vector3(-24, 0, -52), Vector2(43, 14))
	_shore(Vector3(41, 0, -48), Vector2(32, 11))
	_tower(TOWER)
	_pier(trade.position)
	_boundary(bay, MINT, 16)
	_boundary(trade, GOLD, 8)
	_waves()


func light(on: bool) -> void:
	if beacon.visible != on:
		beacon.visible = on


func _physics_process(delta: float) -> void:
	if not is_instance_valid(beacon):
		return
	if beacon.visible:
		_phase += delta
		_beam.rotation.y = PI + sin(_phase * 1.15) * 0.86
	if Engine.get_physics_frames() % 4 == 0:
		_waves()


func _material(tint: Color, lit := false) -> StandardMaterial3D:
	var key := tint.to_rgba32() + (1 << 32 if lit else 0)
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = tint
		if lit:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if tint.a < 1.0:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_materials[key] = mat
	return _materials[key]


func _part(parent: Node3D, shape: Mesh, p: Vector3, tint: Color, lit := false) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = shape
	instance.material_override = _material(tint, lit)
	instance.position = p
	if lit:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


func _round(parent: Node3D, p: Vector3, top: float, bottom: float, h: float, tint: Color, lit := false) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = h
	mesh.radial_segments = 12
	mesh.rings = 1
	return _part(parent, mesh, p, tint, lit)


func _block(p: Vector3, dimensions: Vector3, tint: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	return _part(self, mesh, p, tint)


func _shore(center: Vector3, size: Vector2) -> void:
	# Joined sloping beach and turf, with one matching static collision mesh.
	var vertices := SurfaceTool.new()
	vertices.begin(Mesh.PRIMITIVE_TRIANGLES)
	var strata := [Vector2(1.10, -3), Vector2(0.93, 1.3), Vector2(0.67, 3.1), Vector2(0.58, 3.6), Vector2(0, 4.0)]
	var colors := [Color("#b59267"), Color("#f0d396"), Color("#aaac6e"), Color("#6e915b")]
	var rim := PackedVector3Array()
	for i in 22:
		var a := i * TAU / 22.0
		rim.append(Vector3(cos(a) * size.x, 0, sin(a) * size.y) * _rng.randf_range(0.90, 1.10))
	for i in rim.size():
		var first := rim[i]
		var second := rim[(i + 1) % rim.size()]
		for j in colors.size():
			var outer: Vector2 = strata[j]
			var inner: Vector2 = strata[j + 1]
			var a := first * outer.x + Vector3.UP * outer.y
			var b := second * outer.x + Vector3.UP * outer.y
			var c := first * inner.x + Vector3.UP * inner.y
			var d := second * inner.x + Vector3.UP * inner.y
			vertices.set_color(colors[j].darkened(_rng.randf_range(0.0, 0.08)))
			for v in [a, b, c]:
				vertices.add_vertex(v)
			if inner.x > 0:
				for v in [c, b, d]:
					vertices.add_vertex(v)
		if i % 3 == 0:
			var r := _rng.randf_range(1.0, 2.4)
			var stone := SphereMesh.new()
			stone.radial_segments = 6
			stone.rings = 3
			stone.radius = r
			stone.height = r * 2.45
			var rock := _part(self, stone, center + first * 0.94, Color("#646e70"))
			rock.scale.x = 1.3
			rock.rotation.z = _rng.randf_range(-0.6, 0.6)
		if i % 2 == 1:
			var p := center + first * _rng.randf_range(0.31, 0.54)
			if Vector2(p.x - TOWER.x, p.z - TOWER.z).length() < 5.0:
				continue
			var h := _rng.randf_range(3.2, 6.0)
			_round(self, p + Vector3.UP * 4, 0.25, 0.3, 1.7, WOOD)
			_round(self, p + Vector3.UP * (4 + h * 0.35), 0.0, 1.8, h * 0.72, PINE)
			_round(self, p + Vector3.UP * (4 + h * 0.67), 0.0, 1.28, h * 0.7, Color("#39735d"))
	vertices.generate_normals()
	var beach := MeshInstance3D.new()
	beach.mesh = vertices.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	beach.material_override = material
	beach.position = center
	add_child(beach)
	beach.create_trimesh_collision()


func _tower(base: Vector3) -> void:
	_round(self, base, 4.0, 5.1, 2, IRON)
	for i in 5:
		_round(self, base + Vector3.UP * (2.5 + 3 * i), 3.1 - 0.2 * i, 3.3 - 0.2 * i, 3, IVORY if i % 2 == 0 else RED)
		if i % 2 == 0:
			_block(base + Vector3(0, 2.5 + 3 * i, 3.1 - 0.2 * i), Vector3(0.83, 1.52, 0.46), IRON)
	_round(self, base + Vector3.UP * 16, 3.6, 3.6, 0.6, IRON)
	_round(self, base + Vector3.UP * 17.8, 2, 2, 3, Color("#2e6b77"))
	for i in 12:
		var spoke := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 12.0)
		_round(self, base + spoke * 3.4 + Vector3.UP * 16.9, 0.09, 0.09, 1.3, IRON)
		if i % 2 == 0:
			_round(self, base + spoke * 2 + Vector3.UP * 17.8, 0.16, 0.16, 3.1, IRON)
	var rail := TorusMesh.new()
	rail.inner_radius = 3.29
	rail.outer_radius = 3.51
	_part(self, rail, base + Vector3.UP * 17.5, IRON)
	_round(self, base + Vector3.UP * 20.2, 0.38, 2.75, 2.1, RED)
	_round(self, base + Vector3.UP * 21.7, 0.1, 0.15, 1.3, IRON)
	beacon = Node3D.new()
	beacon.name = "Beacon"
	beacon.position = base + Vector3.UP * 17.8
	add_child(beacon)
	_round(beacon, Vector3.ZERO, 2.14, 2.14, 2.7, Color("#fff6a9"), true)
	var glow := OmniLight3D.new()
	glow.light_color = GOLD
	glow.light_energy = 9.0
	glow.omni_range = 17
	beacon.add_child(glow)
	_beam = Node3D.new()
	beacon.add_child(_beam)
	var shaft := _round(_beam, Vector3(27, -6, 0), 8.0, 1.0, 55, GOLD, true)
	shaft.rotation.z = -1.79
	var rays := ShaderMaterial.new()
	rays.shader = preload("res://voyage/beacon.gdshader")
	rays.render_priority = 10
	shaft.material_override = rays
	light(false)


func _pier(center: Vector3) -> void:
	_shore(center + Vector3(0, 0, -46), Vector2(27, 14))
	var p := center + Vector3(0, 2.2, -31)
	_block(p, Vector3(7, 1.1, 16), WOOD).create_trimesh_collision()
	for i in 15:
		_block(p + Vector3(0, 0.57, i - 7), Vector3(7.2, 0.14, 0.91), WOOD.lightened(0.05 * (i % 3)))
	for i in 6:
		for side in [-1, 1]:
			_round(self, p + Vector3(3 * side, -1.4, i * 3 - 7.5), 0.38, 0.42, 6, IRON)
	for i in 4:
		var post := Vector3(2.6 if i % 2 == 0 else -2.6, 2.4, -5.8 if i < 2 else -0.6)
		_round(self, p + post, 0.12, 0.12, 4.5, WOOD)
		_block(p + Vector3(i % 2 * 2 - 1, 1.55, i / 2.0 * 2.1 + 1.6), Vector3(1.8, 1.8, 1.8), Color("#c9904b"))
	for i in 7:
		_block(p + Vector3(i - 3, 4.63, -3.2), Vector3(1.0, 0.29, 6.7), GOLD if i % 2 == 0 else IVORY)


func _boundary(zone: Area3D, color: Color, count: int) -> void:
	var floats: Array[Node3D] = []
	var radius: float = zone.get_node("Boundary").shape.radius
	for i in count:
		var pos := zone.position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / count) * radius
		floats.append(_buoy(pos, color))
	_ring(floats, color)


func mark_strait(lane: Strait) -> void:
	var entry := to_local(lane.global_position)
	var floats: Array[Node3D] = []
	const SEGMENTS := 13
	for side in [-1, 1]:
		# Trace a single loop, reversing the order on the opposite shore.
		var edge: Vector3 = Vector3.BACK * side * Strait.HALF_WIDTH
		for i in SEGMENTS + 1:
			var section: int = i if side == -1 else SEGMENTS - i
			var p := entry + edge + Vector3.LEFT * section * Strait.LENGTH / SEGMENTS
			var post := _buoy(p, BLUE)
			if section == 0:
				_round(post, Vector3.UP * 3.5, 0.22, 0.3, 6, IRON)
				_round(post, Vector3.UP * 6.7, 0.55, 0.55, 0.9, IVORY, true)
				var flag := BoxMesh.new()
				flag.size = Vector3(4.0, 2.3, 0.16)
				_part(post, flag, Vector3(-2, 5, 0), Color("#197ee6"), true)
			floats.append(post)
		for j in range(1, 4):
			var end: Vector3 = entry + edge + Vector3.LEFT * (Strait.LENGTH if side == -1 else 0.0)
			floats.append(_buoy(end - edge * (j * 0.5), BLUE))
		for j in 3:
			var bank := entry + Vector3.LEFT * ((j + 0.5) * Strait.LENGTH / 3.0)
			bank.z += side * (Strait.HALF_WIDTH + 23.0)
			_shore(bank, Vector2(48, 13 + j * 2))
	_ring(floats, BLUE)
	for i in SEGMENTS:
		var arrow := Node3D.new()
		arrow.position = entry + Vector3.LEFT * ((i + 0.5) * Strait.LENGTH / SEGMENTS)
		add_child(arrow)
		for side in [-1, 1]:
			var arm := BoxMesh.new()
			arm.size = Vector3(6.5, 0.2, 1.1)
			_part(arrow, arm, Vector3(0, 0, side * 2.2), BLUE, true).rotation.y = -side * PI / 4.0
		_arrows.append(arrow)
	_waves()


func _buoy(p: Vector3, color: Color) -> Node3D:
	var buoy := Node3D.new()
	buoy.position = p
	add_child(buoy)
	_round(buoy, Vector3.ZERO, 0.72, 1.05, 1.25, IRON)
	_round(buoy, Vector3.UP, 0.4, 0.58, 1.0, color, true)
	return buoy


func _ring(floats: Array[Node3D], color: Color) -> void:
	var lines := ImmediateMesh.new()
	_part(self, lines, Vector3.ZERO, color, true)
	_rings.append({"buoys": floats, "line": lines})


func _waves() -> void:
	for arrow in _arrows:
		var where := arrow.global_position
		arrow.position.y = _height.call(Vector2(where.x, where.z)) - global_position.y + 0.65
	for ring in _rings:
		var buoys: Array[Node3D] = ring.buoys
		var line: ImmediateMesh = ring.line
		line.clear_surfaces()
		line.surface_begin(Mesh.PRIMITIVE_LINES)
		for buoy in buoys:
			var p := buoy.global_position
			buoy.position.y = _height.call(Vector2(p.x, p.z)) - global_position.y + 0.18
		for i in buoys.size():
			var start := buoys[i].position + Vector3.UP * 0.32
			var end := buoys[(i + 1) % buoys.size()].position + Vector3.UP * 0.32
			for segment in 3:
				line.surface_add_vertex(start.lerp(end, (segment + 0.15) / 3.0))
				line.surface_add_vertex(start.lerp(end, (segment + 0.85) / 3.0))
		line.surface_end()
