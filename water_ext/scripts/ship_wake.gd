class_name ShipWake
extends Node
## Bow foam and fading stern trail for the parent RigidBody3D. Strength follows hull speed relative to the
## ocean current, so a ship drifting with the current leaves no wake.

@export var enabled := true
## Maximum live wake points this ship may own (older points are overwritten).
@export_range(8, 192, 1) var emission_budget := 64
@export var min_relative_speed := 0.5 ## m/s; no wake emitted below this
@export var full_relative_speed := 8.0 ## m/s at which the wake reaches full strength
@export var point_spacing := 5.0 ## metres of travel between emitted points
@export var bow_life := 2.0
@export var stern_life := 10.0
@export var bow_strength := 0.9
@export var stern_strength := 0.7
@export var stern_growth := 2.5 ## final radius / initial radius of a stern point
## Optional hull extents (ship-local); derived from the buoyancy markers when zero.
@export var half_length := 0.0
@export var half_width := 0.0

var field: WakeField
var _body: RigidBody3D
var _pts: Array[Vector4] = [] # x, z, radius0, strength0
var _birth: PackedFloat64Array
var _life: PackedFloat32Array
var _growth: PackedFloat32Array
var _head := 0
var _used := 0
var _since := 0.0
var _bow_z := 0.0
var _stern_z := 0.0
var _center_z := 0.0
var _wait := 0.0


func _ready() -> void:
	_body = get_parent() as RigidBody3D
	if _body == null:
		return
	var min_z := INF
	var max_z := -INF
	var max_x := 0.0
	for m in _body.find_children("*", "Marker3D", true, false):
		min_z = minf(min_z, m.position.z)
		max_z = maxf(max_z, m.position.z)
		max_x = maxf(max_x, absf(m.position.x))
	if half_length <= 0.0:
		half_length = maxf((max_z - min_z) * 0.5, 2.0) if max_z > min_z else 8.0
	if half_width <= 0.0:
		half_width = maxf(max_x, 1.0)
	_center_z = (min_z + max_z) * 0.5 if max_z > min_z else 0.0
	_bow_z = _center_z + half_length * ShipAxes.FORWARD.z
	_stern_z = _center_z - half_length * ShipAxes.FORWARD.z
	_resize()
	var ocean := _body.get("ocean") as OceanWater
	if ocean != null:
		field = ocean.wake_field
		if field != null:
			field.register(self)


func _exit_tree() -> void:
	if field != null and is_instance_valid(field):
		field.unregister(self)


func _resize() -> void:
	_pts.resize(emission_budget)
	_birth.resize(emission_budget)
	_life.resize(emission_budget)
	_growth.resize(emission_budget)
	_head = 0
	_used = 0


func relative_velocity() -> Vector3:
	var v := _body.linear_velocity
	var ocean := _body.get("ocean") as OceanWater
	if ocean != null and ocean.current != null:
		v -= ocean.current.get_velocity(Vector2(_body.global_position.x, _body.global_position.z))
	v.y = 0.0
	return v


func _physics_process(delta: float) -> void:
	if _body == null or not enabled or _pts.size() != emission_budget:
		if _body != null and _pts.size() != emission_budget:
			_resize()
		return
	var v := relative_velocity()
	var speed := v.length()
	if speed < min_relative_speed:
		_since = 0.0
		return
	_since += speed * delta
	if _since < point_spacing:
		return
	_since = 0.0
	var f := smoothstep(min_relative_speed, maxf(full_relative_speed, min_relative_speed + 0.01), speed)
	var now := Time.get_ticks_msec() * 0.001
	var t := _body.global_transform
	var bow: Vector3 = t * Vector3(0, 0, _bow_z)
	var stern: Vector3 = t * Vector3(0, 0, _stern_z)
	var flank := t.basis.x.normalized() * half_width * 0.8
	var mid_z := _bow_z * 0.7 + _center_z * 0.3
	var side: Vector3 = t * Vector3(0, 0, mid_z)
	_push(Vector2(bow.x, bow.z), half_width * 1.3, bow_strength * f, bow_life, 1.4, now)
	_push(Vector2(side.x + flank.x, side.z + flank.z), half_width * 0.7, bow_strength * 0.6 * f, bow_life, 1.5, now)
	_push(Vector2(side.x - flank.x, side.z - flank.z), half_width * 0.7, bow_strength * 0.6 * f, bow_life, 1.5, now)
	_push(Vector2(stern.x, stern.z), half_width * 0.9, stern_strength * f, stern_life, stern_growth, now)


func _push(xz: Vector2, radius: float, strength: float, life: float, growth: float, now: float) -> void:
	_pts[_head] = Vector4(xz.x, xz.y, radius, strength)
	_birth[_head] = now
	_life[_head] = life
	_growth[_head] = growth
	_head = (_head + 1) % emission_budget
	_used = mini(_used + 1, emission_budget)


## Appends live points (x, z, current radius, current strength) to `out`; returns the new count.
func write_points(out: PackedVector4Array, count: int, limit: int, now: float, scale: float) -> int:
	for i in _used:
		if count >= limit:
			break
		var age := now - _birth[i]
		var u := age / _life[i]
		if u >= 1.0:
			continue
		var p := _pts[i]
		var fade := (1.0 - u) * (1.0 - u)
		var grow := lerpf(1.0, _growth[i], u)
		out[count] = Vector4(p.x, p.y, p.z * grow, p.w * fade * scale * smoothstep(0.0, 0.05, u + 0.05))
		count += 1
	return count
