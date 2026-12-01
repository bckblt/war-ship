@tool
extends MeshInstance3D
class_name OceanClipmap

@export var params: OceanParams
@export var follow_path: NodePath = NodePath("../ShipBody")
@export_range(16, 256, 16) var core_segments := 128
@export_range(3, 8, 1) var ring_count := 8
@export var core_half_extent := 32.0

# One snapshot per engine physics frame. The direct body callback can run before
# scene physics processing, so the first physics consumer advances the clock.
var ocean_time: float = 0.0
var _clock_frame: int = -1
var _follow: Node3D
var _mat: ShaderMaterial

func physics_time(delta: float) -> float:
	var frame := Engine.get_physics_frames()
	if frame != _clock_frame and not get_tree().paused:
		_clock_frame = frame
		ocean_time += delta
		_mat.set_shader_parameter("ocean_time", ocean_time)
	return ocean_time

func _physics_process(delta: float) -> void:
	physics_time(delta)


func _ready() -> void:
	if params == null:
		params = load("res://ocean/ocean_params.tres") as OceanParams
	if params == null:
		params = OceanParams.new()
	_follow = get_node_or_null(follow_path) as Node3D
	_build_mesh()
	_setup_material()
	_sync_params()
	set_process(true)

func _process(_delta: float) -> void:
	if _follow == null:
		_follow = get_node_or_null(follow_path) as Node3D
	if _follow:
		var cell := core_half_extent * 2.0 / float(core_segments)
		global_position = Vector3(round(_follow.global_position.x / cell) * cell, global_position.y, round(_follow.global_position.z / cell) * cell)

func _build_mesh() -> void:
	var vertices := PackedVector3Array()
	var uv2s := PackedVector2Array()
	var indices := PackedInt32Array()
	_add_grid(vertices, uv2s, indices, -core_half_extent, core_half_extent, -core_half_extent, core_half_extent, core_segments, core_segments, 0.0)
	var half := core_half_extent
	for level in range(ring_count):
		var outer := half * 2.0
		var seg := maxi(16, core_segments * 2 / (1 << level))
		var radial := maxi(8, core_segments / (1 << (level + 1)))
		_add_grid(vertices, uv2s, indices, -outer, outer, -outer, -half, seg, radial, float(level + 1))
		_add_grid(vertices, uv2s, indices, -outer, outer, half, outer, seg, radial, float(level + 1))
		_add_grid(vertices, uv2s, indices, -outer, -half, -half, half, radial, seg / 2, float(level + 1))
		_add_grid(vertices, uv2s, indices, half, outer, -half, half, radial, seg / 2, float(level + 1))
		half = outer
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_INDEX] = indices
	var generated := ArrayMesh.new()
	generated.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = generated
	custom_aabb = AABB(Vector3(-8192, -12, -8192), Vector3(16384, 24, 16384))

func _add_grid(v: PackedVector3Array, uv: PackedVector2Array, idx: PackedInt32Array, x0: float, x1: float, z0: float, z1: float, sx: int, sz: int, lod: float) -> void:
	var base := v.size()
	for z in range(sz + 1):
		for x in range(sx + 1):
			var fx := float(x) / sx
			var fz := float(z) / sz
			v.append(Vector3(lerpf(x0, x1, fx), 0.0, lerpf(z0, z1, fz)))
			uv.append(Vector2(lod, 0.0))
	for z in range(sz):
		for x in range(sx):
			var a := base + z * (sx + 1) + x
			var b := a + 1
			var c := a + sx + 1
			var d := c + 1
			idx.append_array(PackedInt32Array([a, b, c, b, d, c]))

func _setup_material() -> void:
	var ocean_shader := load("res://ocean/shaders/gerstner_ocean.gdshader") as Shader
	_mat = ShaderMaterial.new()
	_mat.shader = ocean_shader
	material_override = _mat

func _sync_params() -> void:
	if _mat == null or params == null: return
	_mat.set_shader_parameter("wave_count", params.get_wave_count())
	for key in ["wave_directions", "wavelengths", "amplitudes", "steepness", "wind_direction", "wind_strength", "wavelength_scale", "steepness_scale", "foam_amount", "reflection_strength", "crest_subsurface", "far_distance", "deep_color", "shallow_color", "horizon_color", "zenith_color", "foam_color", "sun_color"]:
		var value = params.get(key)
		if key == "wind_direction": value = params.get_wind_direction_normalized()
		_mat.set_shader_parameter(key, value)

func refresh_parameters() -> void:
	_sync_params()
