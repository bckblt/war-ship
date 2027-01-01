extends Node3D
## The hull rolls toward the breach before settling. Spray stays at the waterline.

const DURATION := 5.5
signal finished

var _body: PhysicsBody3D
var _start: Transform3D
var _side: float
var _pitch: float


func begin(body: PhysicsBody3D, breach: Vector3, sea_level: float) -> void:
	_body = body
	_start = body.global_transform
	var local := body.to_local(breach)
	_side = -1.0 if local.x > 0.0 else 1.0
	_pitch = 1.0 if local.z > 0.0 else -1.0
	# Release the dry interior as the deck floods.
	body.get_node("HullWaterMask").remove_from_group(&"hull_water_masks")
	body.process_mode = Node.PROCESS_MODE_DISABLED
	global_position = Vector3(_start.origin.x, sea_level, _start.origin.z)
	global_rotation = Vector3(0.0, _start.basis.get_euler().y, 0.0)
	_spray(-3.4)
	_spray(3.4)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(_submerge, 0.0, 1.0, DURATION)
	tween.tween_callback(_finish)


func _submerge(t: float) -> void:
	var roll := _side * deg_to_rad(64.0) * smoothstep(0.0, 0.83, t)
	var pitch := _pitch * deg_to_rad(22.0) * smoothstep(0.08, 0.9, t)
	var pose := _start
	pose.basis = _start.basis * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll)
	pose.origin.y -= 4.0 * t + 41.0 * t * t * t
	_body.global_transform = pose


func _spray(x: float) -> void:
	var drops := CPUParticles3D.new()
	drops.amount = 220
	drops.lifetime = 1.0
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drops.emission_box_extents = Vector3(1.2, 0.3, 10.0)
	drops.position.x = x
	drops.direction = Vector3(signf(x) * 0.35, 1.0, 0.0)
	drops.spread = 42.0
	drops.initial_velocity_min = 2.0
	drops.initial_velocity_max = 6.0
	drops.gravity = Vector3.DOWN * 9.81
	drops.scale_amount_min = 0.05
	drops.scale_amount_max = 0.3
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bubble := SphereMesh.new()
	bubble.radial_segments = 6
	bubble.rings = 3
	var foam := StandardMaterial3D.new()
	foam.albedo_color = Color("#bbdce1")
	bubble.material = foam
	drops.mesh = bubble
	add_child(drops)
	create_tween().tween_property(drops, "emitting", false, 0.0).set_delay(3.4)


func _finish() -> void:
	_body.queue_free()
	finished.emit()
	queue_free()
