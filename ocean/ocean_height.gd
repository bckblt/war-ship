class_name OceanHeight
extends RefCounted

# This preloaded .tres is the same Resource used by OceanClipmap and the debug UI.
const PARAMS: OceanParams = preload("res://ocean/ocean_params.tres")
const GRAVITY := 9.81
const MAX_INVERSE_STEPS := 18
const INVERSE_TOLERANCE_SQUARED := 1.0e-10

static func get_height(world_xz: Vector2, time: float) -> float:
	var source_xz := _solve_source_xz(world_xz, time)
	return _sample(source_xz, time).height

static func get_normal(world_xz: Vector2, time: float) -> Vector3:
	var source_xz := _solve_source_xz(world_xz, time)
	return _sample(source_xz, time).normal

static func _solve_source_xz(world_xz: Vector2, time: float) -> Vector2:
	var source_xz := world_xz
	for _step in range(MAX_INVERSE_STEPS):
		var horizontal := Vector2.ZERO
		for i in range(PARAMS.get_wave_count()):
			var wave := _wave(i, source_xz, time)
			horizontal += Vector2(wave["direction"]) * float(wave["q"]) * float(wave["amplitude"]) * float(wave["cos_phase"])
		# Stop once reprojecting this source misses the world target by <10 µm.
		var next_source := world_xz - horizontal
		if next_source.distance_squared_to(source_xz) <= INVERSE_TOLERANCE_SQUARED:
			return next_source
		source_xz = next_source
	return source_xz

static func _sample(source_xz: Vector2, time: float) -> Dictionary:
	var height := 0.0
	var tangent_x := Vector3(1.0, 0.0, 0.0)
	var tangent_z := Vector3(0.0, 0.0, 1.0)
	for i in range(PARAMS.get_wave_count()):
		var wave := _wave(i, source_xz, time)
		var d: Vector2 = wave["direction"]
		var a: float = wave["amplitude"]
		var k: float = wave["k"]
		var s: float = wave["sin_phase"]
		var c: float = wave["cos_phase"]
		var q: float = wave["q"]
		height += a * s
		tangent_x += Vector3(-q*a*k*d.x*d.x*s, a*k*d.x*c, -q*a*k*d.x*d.y*s)
		tangent_z += Vector3(-q*a*k*d.x*d.y*s, a*k*d.y*c, -q*a*k*d.y*d.y*s)
	return {"height": height, "normal": tangent_z.cross(tangent_x).normalized()}

static func _wave(index: int, source_xz: Vector2, time: float) -> Dictionary:
	var p := PARAMS
	var wavelength: float = maxf(p.wavelengths[index] * p.wavelength_scale, 0.01)
	var k := TAU / wavelength
	var authored: Vector2 = p.wave_directions[index].normalized()
	var wind := p.get_wind_direction_normalized()
	var wind_blend := clampf(p.wind_strength * 0.35, 0.0, 0.8)
	var direction := authored.lerp(wind, wind_blend).normalized()
	# The debug probe stays in the finest clipmap cell near the ship; at this scale
	# all authored waves pass the shader's wavelength LOD fade unchanged.
	var amplitude: float = p.amplitudes[index] * (0.72 + 0.28 * clampf(p.wind_strength, 0.0, 1.5))
	var q := minf(p.steepness[index] * p.steepness_scale, 0.85) / maxf(k * amplitude * float(PARAMS.get_wave_count()), 0.001)
	var phase := k * direction.dot(source_xz) - time * sqrt(GRAVITY / k) * (0.32 + 0.86 * clampf(p.wind_strength, 0.0, 1.5))
	return {"direction": direction, "k": k, "amplitude": amplitude, "q": q, "sin_phase": sin(phase), "cos_phase": cos(phase)}
