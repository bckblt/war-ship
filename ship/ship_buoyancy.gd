extends RigidBody3D

const HullSample = preload("res://ship/buoyancy_sample.gd")

@export var ocean_path: NodePath = NodePath("../Ocean")
## Optional ocean_v2 source for the physics clock, wave heights and water velocities.
@export var ocean_provider: WeatherController
@export var buoyancy_strength := 5000.0
@export var water_drag := 520.0
@export var max_sample_depth := 2.2

@export_group("Hydrostatic hull samples")
@export var seawater_density := 1025.0 # kg/m³
@export var reference_buoyancy_height := 0.0 # ship-local metres
@export var reserve_volume_ratio := 2.5 # maximum displacement / reference displacement
@export var vertical_drag_per_area := 3500.0 # N·s/m³
@export var horizontal_drag_per_area := 155.0 # N·s/m³

@export var wake_enabled := true
var ocean: OceanWater
var buoyancy_markers: Array[Marker3D] = []

func _ready() -> void:
	can_sleep = false
	if ocean_provider == null:
		ocean = get_node_or_null(ocean_path) as OceanWater
	if wake_enabled and ocean != null and find_child("ShipWake", false, false) == null:
		var wake := ShipWake.new()
		wake.name = "ShipWake"
		add_child(wake)
	for node in find_children("*", "Marker3D", true, false):
		if node is Marker3D:
			buoyancy_markers.append(node)
	if not buoyancy_markers.any(func(marker): return marker is HullSample):
		linear_damp = 0.35
		angular_damp = 1.1

func _surface_height_at(world_point: Vector3, time: float) -> float:
	var xz := Vector2(world_point.x, world_point.z)
	if ocean_provider != null:
		return ocean_provider.sampler.sample_surface(xz, time).height_m
	return ocean.global_position.y + WaterHeight.get_height(xz, time)


# Water velocity at the force application point, in world axes.
func _current_at(world_point: Vector3, time: float) -> Vector3:
	var xz := Vector2(world_point.x, world_point.z)
	if ocean_provider != null:
		return ocean_provider.sampler.sample_surface(xz, time).water_velocity_m_s
	if ocean == null or ocean.current == null:
		return Vector3.ZERO
	return ocean.current.get_velocity(xz)


func horizontal_speed_through_water_m_s() -> float:
	return horizontal_velocity_through_water_m_s().length()


func horizontal_velocity_through_water_m_s() -> Vector3:
	var time := 0.0
	if ocean_provider != null and is_instance_valid(ocean_provider.clock):
		time = ocean_provider.clock.simulation_time_s
	var relative_velocity := linear_velocity - _current_at(global_position, time)
	relative_velocity.y = 0.0
	return relative_velocity


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if buoyancy_markers.is_empty():
		return
	var time: float
	if ocean_provider != null:
		if not is_instance_valid(ocean_provider.clock):
			return
		time = ocean_provider.clock.physics_time(state.step)
	elif ocean != null:
		time = ocean.physics_time(state.step)
	else:
		return
	for marker in buoyancy_markers:
		if marker is HullSample:
			_apply_hull_sample(state, marker, time)
			continue
		var local_point: Vector3 = marker.position
		var world_offset: Vector3 = state.transform.basis * local_point
		var world_point: Vector3 = state.transform.origin + world_offset
		var water_y := _surface_height_at(world_point, time)
		var depth := clampf(water_y - world_point.y, 0.0, max_sample_depth)
		if depth <= 0.0:
			continue
		var submerged_fraction := clampf(depth / maxf(max_sample_depth, 0.001), 0.0, 1.0)
		var lift := minf(buoyancy_strength * depth, mass * 9.81 * 0.6)
		var point_velocity := state.get_velocity_at_local_position(world_offset) - _current_at(world_point, time)
		var drag_force := -point_velocity * water_drag * submerged_fraction
		state.apply_force(Vector3.UP * lift + drag_force, world_offset)

## Horizontal hull resistance of one sample (N, world space) from water-relative velocity; subclasses may override.
func _horizontal_hull_drag(_basis: Basis, velocity: Vector3, wetted_area: float) -> Vector3:
	return Vector3(-velocity.x, 0.0, -velocity.z) * horizontal_drag_per_area * wetted_area


func _apply_hull_sample(state: PhysicsDirectBodyState3D, sample: HullSample, time: float) -> void:
	var reference_point := sample.position + sample.waterplane_offset
	var world_point := state.transform * reference_point
	var surface := _surface_height_at(world_point, time)
	# Linearized displaced volume: preload and tangent stiffness are independent.
	var immersion := surface - world_point.y
	var volume := clampf(sample.reference_volume + sample.waterplane_area * immersion,
			0.0, sample.reference_volume * reserve_volume_ratio)
	if volume <= 0.0 or sample.waterplane_area <= 0.0:
		return

	var lift := seawater_density * 9.81 * volume
	# Integrate incremental displacement acting at the waterplane to update its first moment.
	var delta_volume := volume - sample.reference_volume
	var added_height := reference_point.y + 0.5 * delta_volume / sample.waterplane_area
	var buoyancy_y := (sample.reference_volume * reference_buoyancy_height + delta_volume * added_height) / volume
	# A nearly dry linearized patch must not acquire an unbounded moment arm.
	buoyancy_y = clampf(buoyancy_y, minf(sample.position.y, reference_buoyancy_height), maxf(reference_point.y, added_height))
	var force_point := Vector3(reference_point.x, buoyancy_y, reference_point.z)
	var world_offset := state.transform.basis * force_point
	var water_velocity := _current_at(state.transform.origin + world_offset, time)
	var velocity := state.linear_velocity + state.angular_velocity.cross(world_offset - state.center_of_mass) - water_velocity
	var wetted_area := sample.waterplane_area * minf(volume / sample.reference_volume, 1.5)
	var drag_force := (Vector3.UP * (-velocity.y * vertical_drag_per_area * wetted_area) + _horizontal_hull_drag(state.transform.basis, velocity, wetted_area)).limit_length(lift)
	state.apply_force(Vector3.UP * lift + drag_force, world_offset)
