extends Node3D
## Visual only. Each emitter follows the deck, while smoke drifts away in world space.


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	position.y = 5.0
	var texture := GradientTexture2D.new()
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.gradient = Gradient.new()
	texture.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	for z in [-5.0, 3.0]:
		_plume(texture, z, false)
		_plume(texture, z, true)
	var glow := OmniLight3D.new()
	glow.light_color = Color("#ff892e")
	glow.light_energy = 7
	glow.omni_range = 13
	glow.position.y = 2
	add_child(glow)


func _plume(texture: Texture2D, z: float, smoke: bool) -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.albedo_texture = texture
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	var quad := QuadMesh.new()
	quad.size = Vector2(6, 6) if smoke else Vector2(3, 5)
	quad.material = material
	var plume := CPUParticles3D.new()
	plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plume.mesh = quad
	plume.amount = 36 if smoke else 64
	plume.lifetime = 3.2 if smoke else 1.25
	plume.position = Vector3(0, 6 if smoke else 0, z)
	plume.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	plume.emission_box_extents = Vector3(1.8, 0.4, 2.8)
	plume.direction = Vector3.UP
	plume.spread = 16
	plume.initial_velocity_min = 2.0
	plume.initial_velocity_max = 5.0
	plume.gravity = Vector3(-2.1, 2, 0.6) if smoke else Vector3(-0.6, 4, 0)
	plume.scale_amount_min = 0.6
	plume.scale_amount_max = 1.4
	plume.scale_amount_curve = Curve.new()
	plume.scale_amount_curve.add_point(Vector2(0, 0.55 if smoke else 1.0))
	plume.scale_amount_curve.add_point(Vector2(1, 1.0 if smoke else 0.1))
	plume.color_ramp = Gradient.new()
	if smoke:
		plume.color_ramp.colors = PackedColorArray([Color("#251e1baa"), Color("#564a4300")])
	else:
		plume.color_ramp.colors = PackedColorArray([Color("#ffe169"), Color("#bd140000")])
		plume.color_ramp.add_point(0.4, Color("#ff5306fa"))
	add_child(plume)
