extends MeshInstance3D
## One analytic ballistic path in world space. Only its first contact is reported.

enum Kind { HULL, WATER, OBSTACLE, RIG }
enum Ammo { IRON, CHAIN, FIRE }

class Impact:
	var shot_id: int
	var shooter_id: StringName
	var kind: Kind
	var ammo := Ammo.IRON
	var position: Vector3
	var target_id: StringName

signal impacted(hit: Impact)

# Physical FFT wavelengths start at about 1.8 m. Probe inside long steps too.
const WATER_STEP_M := 0.25
const REFINEMENTS := 12

var shooter_id: StringName
var ammo := Ammo.IRON
var start: Vector3
var velocity: Vector3
var age := 0.0
var _gravity: float
var _lifetime: float
var _surface_height: Callable
var _ray: PhysicsRayQueryParameters3D


static func flight_ray(shooter: CollisionObject3D, load_type: Ammo) -> PhysicsRayQueryParameters3D:
	var ray := PhysicsRayQueryParameters3D.new()
	var exclusions: Array[RID] = [shooter.get_rid()]
	if load_type == Ammo.CHAIN:
		ray.collide_with_areas = true
		var own_rig := shooter.get_node_or_null("RigTarget") as Area3D
		if own_rig != null:
			exclusions.append(own_rig.get_rid())
	ray.exclude = exclusions
	ray.hit_from_inside = true
	return ray


func launch(shooter: CollisionObject3D, muzzle: Vector3, initial_velocity: Vector3,
		gravity: float, lifetime: float, surface_height: Callable, load_type := Ammo.IRON) -> void:
	shooter_id = shooter.get_meta(&"combat_id")
	ammo = load_type
	_ray = flight_ray(shooter, ammo)
	start = muzzle
	global_position = start
	velocity = initial_velocity
	_gravity = gravity
	_lifetime = lifetime
	_surface_height = surface_height


func position_at(seconds: float) -> Vector3:
	return start + velocity * seconds + Vector3.DOWN * (0.5 * _gravity * seconds * seconds)


func _physics_process(delta: float) -> void:
	var previous := global_position
	age = minf(age + delta, _lifetime)
	var next := position_at(age)
	_ray.from = previous
	_ray.to = next
	var solid := get_world_3d().direct_space_state.intersect_ray(_ray)
	# A water crossing beyond the nearest solid cannot be the first contact.
	var end: Vector3 = solid.get("position", next)
	var fraction := _water_fraction(previous, end)
	if fraction >= 0.0:
		_finish(Kind.WATER, previous.lerp(end, fraction))
	elif not solid.is_empty():
		var body: CollisionObject3D = solid.collider
		var target_id: StringName = body.get_meta(&"combat_id", &"")
		var kind := Kind.RIG if body is Area3D else Kind.HULL
		_finish(kind if not target_id.is_empty() else Kind.OBSTACLE, end, target_id)
	elif age >= _lifetime:
		queue_free()
	else:
		global_position = next


func _submerged(point: Vector3) -> bool:
	return point.y <= float(_surface_height.call(point))


func _water_fraction(a: Vector3, b: Vector3) -> float:
	if _submerged(a):
		return 0.0
	var segments := maxi(1, ceili(a.distance_to(b) / WATER_STEP_M))
	var low := 0.0
	for i in range(1, segments + 1):
		var high := float(i) / segments
		if _submerged(a.lerp(b, high)):
			for j in REFINEMENTS:
				var mid := (low + high) * 0.5
				if _submerged(a.lerp(b, mid)):
					high = mid
				else:
					low = mid
			return high
		low = high
	return -1.0


func _finish(kind: Kind, point: Vector3, target_id: StringName = &"") -> void:
	set_physics_process(false)
	global_position = point
	var hit := Impact.new()
	hit.shot_id = get_instance_id()
	hit.shooter_id = shooter_id
	hit.kind = kind
	hit.ammo = ammo
	hit.position = point
	hit.target_id = target_id
	queue_free()
	impacted.emit(hit)
