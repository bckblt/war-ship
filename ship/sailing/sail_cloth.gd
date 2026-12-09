extends RefCounted

const SHADER := preload("res://ship/sailing/sail_deform.gdshader")
const REFERENCE_SPEED_M_S := 10.0
var _sheets: Dictionary[int, MeshInstance3D] = {}
var _materials: Dictionary[Material, ShaderMaterial] = {}

func bind_sheet(index: int, mesh: MeshInstance3D, rig: SailRig) -> void:
	var sail := rig.sails[index]
	if rig.cloth_map == null or sail.cloth_row < 0:
		return
	for surface in mesh.mesh.get_surface_count():
		var source := mesh.get_active_material(surface) as StandardMaterial3D
		if source == null or source.resource_name != rig.cloth_material_name:
			continue
		if not _materials.has(source):
			var mat := ShaderMaterial.new()
			mat.shader = SHADER
			mat.set_shader_parameter("cloth_map", rig.cloth_map)
			mat.set_shader_parameter("cloth_albedo", source.albedo_texture)
			mat.set_shader_parameter("cloth_normal", source.normal_texture)
			mat.set_shader_parameter("normal_depth", source.normal_scale)
			mat.set_shader_parameter("tint", source.albedo_color)
			mat.set_shader_parameter("roughness", source.roughness)
			mat.set_shader_parameter("metallic", source.metallic)
			mat.set_shader_parameter("specular", source.metallic_specular)
			_materials[source] = mat
		mesh.set_surface_override_material(surface, _materials[source])
		mesh.set_instance_shader_parameter("sheet_row", sail.cloth_row)
		_sheets[index] = mesh

func update(ship: BaseShip, controller: SailController) -> void:
	var result := ship.last_sail_result
	if result == null or _sheets.is_empty():
		return
	var rig := controller.rig
	# Bearing is wind-from, clockwise to starboard. The aerodynamic result already includes local gusts.
	var wind := -(ShipAxes.FORWARD * cos(result.bearing) + ShipAxes.STARBOARD * sin(result.bearing))
	var pressure := result.pressure / 100.0 # relative to a 10 m/s breeze
	for i in _sheets:
		var mesh := _sheets[i]
		if not mesh.visible:
			continue
		var sail := rig.sails[i]
		var normal := sail.trim_transform(controller.angles[i]).basis * sail.rest_normal
		var incidence := wind.dot(normal)
		var normal_pressure := pressure * incidence * absf(incidence)
		# A bounded response keeps the cloth from stretching without limit in storms.
		var fill := normal_pressure / (1.0 + absf(normal_pressure))
		var deployment := controller.deployment[i]
		var efficiency := clampf(result.efficiency[i] / maxf(deployment, 0.001), 0.0, 1.0)
		var flutter := pressure / (1.0 + pressure) * (1.0 - efficiency)
		_set_load(mesh, ship.global_basis * normal, fill, flutter, rig, sail.height * deployment)

func update_from_airflow(i: int, ship: BaseShip, controller: SailController, wind_local_m_s: Vector3, trim_rad: float) -> void:
	var mesh: MeshInstance3D = _sheets.get(i)
	if mesh == null or not mesh.visible:
		return
	var rig := controller.rig
	var sail := rig.sails[i]
	var normal := (sail.trim_transform(trim_rad).basis * sail.rest_normal).normalized()
	var flow := wind_local_m_s / REFERENCE_SPEED_M_S
	var across := flow.dot(normal)
	var normal_pressure := across * absf(across)
	var fill := normal_pressure / (1.0 + absf(normal_pressure))
	# Flow along the sheet drives flutter, strongest when the sail is edge-on.
	var flutter := flow.slide(normal).length_squared() / (1.0 + flow.length_squared())
	_set_load(mesh, ship.global_basis * normal, fill, flutter, rig, sail.height * controller.deployment[i])

func _set_load(mesh: MeshInstance3D, world_normal: Vector3, fill: float, flutter: float, rig: SailRig, visible_height: float) -> void:
	mesh.set_instance_shader_parameter("sheet_normal", world_normal.normalized())
	mesh.set_instance_shader_parameter("cloth_load", Vector2(fill * rig.billow_fraction, flutter * rig.flutter_fraction) * visible_height)
