class_name SailEfficiency
extends RefCounted
## Shared sail efficiency model. Pure calculation (no forces applied): turns true local wind plus the instantaneous
## SailController state into per-sail efficiency and signed ship-local force factors for the 4.07 force model.
##
## Bearing convention (ShipAxes): wind bearing is where the wind comes FROM relative to the bow, 0 ahead, positive starboard.
## Per-sail ideal bearing and peak are derived from the SailConfigSet by interpolating over the sail's yard angle, so
## intermediate transition angles blend smoothly between configurations. Everything asset-specific lives in the resources.

var rig: SailRig
var config_set: SailConfigSet
var physics: ShipPhysicsConfig
## Per sail: sorted PackedVector3Array of (angle_deg, ideal_bearing_deg in [0,360), peak).
var _tables: Array[PackedVector3Array] = []


class Result extends RefCounted:
	var bearing := 0.0 ## rad, true wind bearing relative to bow
	var wind_speed := 0.0
	var pressure := 0.0 ## max(speed, min_breeze)^2, for the 4.07 force scale
	var efficiency := PackedFloat32Array() ## per sail, 0..peak, curve value (no direction gate)
	var propulsion := PackedFloat32Array() ## per sail, >= 0 forward drive (efficiency x forward gate)
	var forward := PackedFloat32Array() ## per sail, signed along ShipAxes.FORWARD (negative = reverse)
	var lateral := PackedFloat32Array() ## per sail, signed along ShipAxes.STARBOARD
	var total_propulsion := 0.0
	var total_forward := 0.0
	var total_lateral := 0.0


func setup(p_rig: SailRig, p_set: SailConfigSet, p_physics: ShipPhysicsConfig) -> void:
	rig = p_rig
	config_set = p_set
	physics = p_physics
	_tables.clear()
	for sail in rig.sails:
		var rows: Array[Vector3] = []
		for c in config_set.configs:
			if c.peak_thrust > 0.0 and c.is_deployed(sail.id):
				rows.append(Vector3(rad_to_deg(c.angle_rad(sail.id)), fposmod(c.ideal_bearing_deg, 360.0), c.peak_thrust))
		rows.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x < b.x)
		_tables.append(PackedVector3Array(rows))


## Bearing (rad) of a world-space wind velocity (xz = world x, z) relative to the ship's bow.
static func wind_bearing(wind_xz: Vector2, ship_transform: Transform3D) -> float:
	var local := ship_transform.basis.inverse() * Vector3(wind_xz.x, 0.0, wind_xz.y)
	var fwd := local.dot(ShipAxes.FORWARD)
	var stbd := local.dot(ShipAxes.STARBOARD)
	return atan2(-stbd, -fwd)


## Ideal bearing (deg, [0,360)) and peak for a sail at yard angle `angle` (rad), interpolated and clamped.
func ideal_for_angle(sail_index: int, angle: float) -> Vector2:
	var t := _tables[sail_index]
	if t.is_empty():
		return Vector2(0.0, 0.0)
	var a := rad_to_deg(angle)
	if a <= t[0].x:
		return Vector2(t[0].y, t[0].z)
	for i in range(1, t.size()):
		if a <= t[i].x:
			var k := (a - t[i - 1].x) / maxf(t[i].x - t[i - 1].x, 0.0001)
			return Vector2(lerpf(t[i - 1].y, t[i].y, k), lerpf(t[i - 1].z, t[i].z, k))
	var l := t[t.size() - 1]
	return Vector2(l.y, l.z)


## Smooth cos^2 window of the angular error, 0 beyond `width_deg`. Mirror-symmetric in the error.
static func curve(bearing_deg: float, ideal_deg: float, width_deg: float) -> float:
	var d := absf(wrapf(bearing_deg - ideal_deg, -180.0, 180.0))
	if d >= width_deg:
		return 0.0
	var c := cos(PI * 0.5 * d / width_deg)
	return c * c


## Zero at 0 and +-90 deg (no forward drive head-to-wind or beam-on), 1 from `forward_gate_end_deg` aft.
func forward_gate(bearing_deg: float) -> float:
	var b := absf(wrapf(bearing_deg, -180.0, 180.0))
	if b < 90.0:
		return sin(deg_to_rad(2.0 * b))
	return smoothstep(90.0, maxf(physics.forward_gate_end_deg, 90.001), b)


func width_for(ideal_deg: float) -> float:
	var a := absf(wrapf(ideal_deg, -180.0, 180.0))
	var k := clampf((a - 45.0) / 90.0, 0.0, 1.0)
	return lerpf(physics.efficiency_width_forward_deg, physics.efficiency_width_aft_deg, k)


## `angles` (rad) and `deployment` (0..1) are the controller's instantaneous arrays, parallel to rig.sails.
func evaluate(wind_xz: Vector2, ship_transform: Transform3D, angles: PackedFloat32Array, deployment: PackedFloat32Array) -> Result:
	var r := Result.new()
	var n := rig.sails.size()
	for arr in [r.efficiency, r.propulsion, r.forward, r.lateral]:
		arr.resize(n)
	r.bearing = wind_bearing(wind_xz, ship_transform)
	r.wind_speed = wind_xz.length()
	r.pressure = maxf(r.wind_speed, physics.min_breeze) ** 2
	var b_deg := rad_to_deg(r.bearing)
	var gate := forward_gate(b_deg)
	var sb := sin(r.bearing)
	var cb := cos(r.bearing)
	for i in n:
		var d := clampf(deployment[i], 0.0, 1.0)
		var ip := ideal_for_angle(i, angles[i])
		var shape := curve(b_deg, ip.x, width_for(ip.x))
		var e := d * ip.y * shape
		var prop := e * gate
		# Off-ideal deployed sail is pushed along the wind: reverse when the wind comes from ahead.
		var drag := physics.wrong_set_drag_coefficient * d * (1.0 - shape)
		r.efficiency[i] = e
		r.propulsion[i] = prop
		r.forward[i] = prop - drag * cb
		r.lateral[i] = -sb * (physics.lateral_force_coefficient * prop + drag)
		r.total_propulsion += prop
		r.total_forward += r.forward[i]
		r.total_lateral += r.lateral[i]
	return r


## Forward drive as a fraction of the whole rig: sum(area * propulsion) / sum(area). Used for HUD guidance only.
func drive_of(r: Result) -> float:
	var total := 0.0
	var area := 0.0
	for i in rig.sails.size():
		total += rig.sails[i].area * r.propulsion[i]
		area += rig.sails[i].area
	return total / maxf(area, 0.0001)


## Settled drive of configuration `key` (all transitions finished) for the given wind and ship transform.
func config_drive(wind_xz: Vector2, ship_transform: Transform3D, key: int) -> float:
	var c := config_set.get_config(key)
	if c == null:
		return 0.0
	var n := rig.sails.size()
	var angles := PackedFloat32Array()
	var deployment := PackedFloat32Array()
	angles.resize(n)
	deployment.resize(n)
	for i in n:
		var id := rig.sails[i].id
		angles[i] = c.angle_rad(id)
		deployment[i] = 1.0 if c.is_deployed(id) else 0.0
	return drive_of(evaluate(wind_xz, ship_transform, angles, deployment))


## Best key 1-6 for the wind: Vector2(key, drive). Key 4 (closed) is never recommended.
func best_config(wind_xz: Vector2, ship_transform: Transform3D) -> Vector2:
	var best := Vector2(4.0, 0.0)
	for key in [1, 2, 3, 5, 6]:
		var d := config_drive(wind_xz, ship_transform, key)
		if d > best.y:
			best = Vector2(key, d)
	return best


## Scans the ship turning toward `turn_sign` (+1 port, -1 starboard) in `step_deg` increments for the first heading with
## a viable sail. Returns Vector3(key, degrees_to_turn, drive); degrees is -1 when none exists.
func next_viable(wind_xz: Vector2, ship_transform: Transform3D, turn_sign: float, min_drive: float, step_deg := 2.0) -> Vector3:
	var deg := step_deg
	while deg <= 180.0:
		var t := Transform3D(Basis(Vector3.UP, deg_to_rad(turn_sign * deg)) * ship_transform.basis, ship_transform.origin)
		var b := best_config(wind_xz, t)
		if b.y >= min_drive:
			return Vector3(b.x, deg, b.y)
		deg += step_deg
	return Vector3(0.0, -1.0, 0.0)
