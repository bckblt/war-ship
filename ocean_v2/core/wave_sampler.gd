class_name WaveSampler
extends RefCounted
## Samples linear waves at fixed world XZ coordinates (Vector2(x, z), in meters).

class SurfaceSample:
	var height_m := SeaState.SEA_LEVEL_Y_M
	var normal := Vector3.UP
	## Linear deep-water orbital velocity at mean sea level, in world axes.
	var water_velocity_m_s := Vector3.ZERO
	var vertical_velocity_m_s: float:
		get:
			return water_velocity_m_s.y
		set(value):
			water_velocity_m_s.y = value

var _spectrum: WaveSpectrum
var _clock: OceanClock


func _init(spectrum: WaveSpectrum, clock: OceanClock) -> void:
	_spectrum = spectrum
	_clock = clock


func sample(world_xz: Vector2) -> SurfaceSample:
	return sample_surface(world_xz, _clock.simulation_time_s)


func sample_at_time(world_xz: Vector2, simulation_time_s: float) -> SurfaceSample:
	return sample_surface(world_xz, simulation_time_s)


func sample_surface(world_xz: Vector2, simulation_time: float) -> SurfaceSample:
	return sample_snapshot(world_xz, _spectrum.get_snapshot(simulation_time))


static func sample_snapshot(world_xz: Vector2, snapshot: WaveSpectrum.Snapshot) -> SurfaceSample:
	var surface := SurfaceSample.new()
	var gradient := Vector2.ZERO
	for i in range(snapshot.coefficients.size()):
		var wave := snapshot.coefficients[i]
		var k := Vector2(wave.x, wave.y)
		var phase := k.dot(world_xz) + snapshot.phase_offsets_rad[i]
		var elevation := wave.w * cos(phase)
		var amplitude_sin := wave.w * sin(phase)
		surface.height_m += elevation
		gradient -= amplitude_sin * k
		var horizontal := k.normalized() * (wave.z * elevation)
		surface.water_velocity_m_s += Vector3(horizontal.x, wave.z * amplitude_sin, horizontal.y)

	surface.normal = Vector3(-gradient.x, 1.0, -gradient.y).normalized()
	return surface
