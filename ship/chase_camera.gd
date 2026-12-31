extends Camera3D

const CLEARANCE_ROUNDING_MARGIN := 0.00025 # Metres, only on a corrected pose.

# A skinned vertex is a weighted average of its bind-transformed positions.
# Enclosing every possible influence also encloses the blend, without reading vertex buffers.
class RigBounds:
	var skeleton: Skeleton3D
	var mesh_to_ship: Transform3D
	var reference_boxes: Dictionary[int, AABB] = {}
	var inverse_reference_poses: Dictionary[int, Transform3D] = {}

	func include_skin(skin: Skin, source: AABB) -> void:
		for i in range(skin.get_bind_count()):
			var name := skin.get_bind_name(i)
			var bone := skin.get_bind_bone(i) if name.is_empty() else skeleton.find_bone(name)
			if bone < 0 or bone >= skeleton.get_bone_count():
				push_warning("ChaseCamera: unresolved skin bind %d on %s." % [i, skeleton.name])
				continue
			var pose := skeleton.get_bone_global_pose(bone)
			if not inverse_reference_poses.has(bone):
				inverse_reference_poses[bone] = pose.affine_inverse()
			# Store in the imported pose axes to avoid expanding boxes twice at startup.
			var box := (pose * skin.get_bind_pose(i)) * source
			if reference_boxes.has(bone):
				box = box.merge(reference_boxes[bone])
			reference_boxes[bone] = box

	func extend_bounds(bounds: AABB) -> AABB:
		for bone in reference_boxes:
			var delta_pose := skeleton.get_bone_global_pose(bone) * inverse_reference_poses[bone]
			bounds = bounds.merge((mesh_to_ship * delta_pose) * reference_boxes[bone])
		return bounds


@export var camera_offset := Vector3(7.0, 19.0, 14.0)
@export_range(0.0, 1.0, 0.001, "or_greater", "suffix:s") var follow_half_life := 0.06
@export_range(0.0, 5.0, 0.01, "or_greater", "suffix:m") var max_follow_lag := 0.30
@export_range(0.0, 100.0, 0.1, "or_greater", "suffix:m") var teleport_threshold := 10.0
@export_range(0.0, 10.0, 0.01, "or_greater", "suffix:m") var water_clearance := 0.75
@export_range(0.0, 10.0, 0.01, "or_greater", "suffix:m") var ship_clearance := 0.50

@export_group("Orbit")
@export_range(0.0, 2.0, 0.001, "or_greater", "suffix:s") var reset_half_life := 0.10
@export_range(0.0, 2.0, 0.01, "or_greater") var horizontal_sensitivity_deg := 0.20
@export_range(0.0, 2.0, 0.01, "or_greater") var vertical_sensitivity_deg := 0.20
@export_range(1.0, 89.0, 0.1, "degrees") var min_elevation_deg := 25.0
@export_range(1.0, 89.0, 0.1, "degrees") var max_elevation_deg := 80.0

@export_group("Zoom")
@export_range(0.1, 100.0, 0.1, "or_greater") var default_zoom_size := 15.5
@export_range(0.1, 100.0, 0.1, "or_greater") var min_zoom_size := 9.3
@export_range(0.1, 100.0, 0.1, "or_greater") var max_zoom_size := 31.0
@export_range(1.01, 3.0, 0.01, "or_greater") var zoom_step_multiplier := 1.12
@export_range(0.0, 1.0, 0.001, "or_greater", "suffix:s") var zoom_half_life := 0.08

@onready var ship := get_parent_node_3d()
var _smoothed_anchor: Vector3
var _previous_target: Vector3
var _water_issue := ""
var _orbit_dragging := false
var orbit_blocked := false:
	set(value):
		orbit_blocked = value
		if value:
			_end_orbit_drag(false)
var _previous_mouse_mode: Input.MouseMode
var _drag_origin: Vector2
var _azimuth_deg: float
var _elevation_deg: float
var _default_azimuth: float
var _default_elevation: float
var _resetting := false
var _orbit_radius: float
var _orbit_offset: Vector3
var current_zoom_size: float
var target_zoom_size: float
var requested_radius: float
var _static_ship_bounds := AABB()
var _ship_bounds := AABB()
var _rig_bounds: Array[RigBounds] = []
var _bounds_dirty := false


func _ready() -> void:
	top_level = true
	# The camera writes its final render pose directly, even when the ship is interpolated.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	projection = Camera3D.PROJECTION_ORTHOGONAL
	target_zoom_size = _clamp_zoom(default_zoom_size)
	current_zoom_size = target_zoom_size
	size = current_zoom_size
	_orbit_offset = camera_offset
	_orbit_radius = camera_offset.length()
	_azimuth_deg = rad_to_deg(atan2(camera_offset.x, camera_offset.z))
	_elevation_deg = rad_to_deg(atan2(camera_offset.y, Vector2(camera_offset.x, camera_offset.z).length()))
	_default_azimuth = _azimuth_deg
	_default_elevation = clampf(_elevation_deg, min_elevation_deg, max_elevation_deg)
	get_window().focus_exited.connect(_end_orbit_drag.bind(false))
	# ShipBody creates its convex hull in its own _ready(), after its children.
	if ship.is_node_ready():
		_initialize_ship_bounds()
	else:
		ship.ready.connect(_initialize_ship_bounds, CONNECT_ONE_SHOT)


func _initialize_ship_bounds() -> void:
	var world_to_ship := ship.global_transform.affine_inverse()
	for item in ship.find_children("*", "MeshInstance3D", true, false):
		var instance := item as MeshInstance3D
		if instance.mesh == null:
			continue
		var mesh_to_ship := world_to_ship * instance.global_transform
		var source := instance.get_aabb()
		if instance.custom_aabb != AABB():
			source = source.merge(instance.custom_aabb)
		_static_ship_bounds = _static_ship_bounds.merge(mesh_to_ship * source)
		if instance.skin != null:
			var skeleton := instance.get_node_or_null(instance.skeleton) as Skeleton3D
			if skeleton != null:
				_rig_for(skeleton, mesh_to_ship).include_skin(instance.skin, source)
			else:
				push_warning("ChaseCamera: no skeleton for %s." % instance.name)
	for item in ship.find_children("*", "CollisionShape3D", true, false):
		var collider := item as CollisionShape3D
		if collider.shape != null and not collider.disabled:
			var shape_bounds := collider.shape.get_debug_mesh().get_aabb()
			_static_ship_bounds = _static_ship_bounds.merge((world_to_ship * collider.global_transform) * shape_bounds)
	_refresh_ship_bounds()
	var target_pose := _target_transform()
	_previous_target = target_pose.origin
	_smoothed_anchor = _previous_target
	_place_camera(target_pose)


func _rig_for(skeleton: Skeleton3D, mesh_to_ship: Transform3D) -> RigBounds:
	for rig in _rig_bounds:
		if rig.skeleton == skeleton and rig.mesh_to_ship == mesh_to_ship:
			return rig
	var rig := RigBounds.new()
	rig.skeleton = skeleton
	rig.mesh_to_ship = mesh_to_ship
	_rig_bounds.append(rig)
	if not skeleton.skeleton_updated.is_connected(_mark_bounds_dirty):
		skeleton.skeleton_updated.connect(_mark_bounds_dirty)
	return rig


func _mark_bounds_dirty() -> void:
	_bounds_dirty = true
	_apply_pending_bounds.call_deferred()


func _apply_pending_bounds() -> void:
	if _bounds_dirty and is_inside_tree():
		_refresh_ship_bounds()
		_place_camera(_target_transform())


func _refresh_ship_bounds() -> void:
	_ship_bounds = _static_ship_bounds
	for rig in _rig_bounds:
		_ship_bounds = rig.extend_bounds(_ship_bounds)
	_bounds_dirty = false


func _unhandled_input(event: InputEvent) -> void:
	if not is_current():
		return
	if event is InputEventKey and event.keycode == KEY_V:
		var focus := get_viewport().gui_get_focus_owner()
		if event.pressed and not event.echo and not event.is_canceled() and not (focus is LineEdit or focus is TextEdit):
			_resetting = true
			target_zoom_size = _clamp_zoom(default_zoom_size)
			get_viewport().set_input_as_handled()
		return
	if not event is InputEventMouseButton:
		return
	if not event.pressed or event.is_canceled() or not get_viewport().get_visible_rect().has_point(event.position):
		return
	if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		# Controls can pass wheel events on even when the pointer is over them.
		if get_viewport().gui_get_hovered_control() != null:
			return
		_cancel_reset()
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			target_zoom_size = _clamp_zoom(target_zoom_size / zoom_step_multiplier)
		else:
			target_zoom_size = _clamp_zoom(target_zoom_size * zoom_step_multiplier)
		get_viewport().set_input_as_handled()
		return
	if event.button_index != MOUSE_BUTTON_LEFT or _orbit_dragging or orbit_blocked:
		return
	# Controls get first refusal on the press. Capture only a gameplay drag.
	_drag_origin = event.position
	_previous_mouse_mode = Input.mouse_mode
	_orbit_dragging = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not _orbit_dragging:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed or event.is_canceled():
			_end_orbit_drag()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_end_orbit_drag()
			return
		# Physical pixels keep sensitivity independent of viewport stretch.
		var motion: Vector2 = event.screen_relative
		if motion == Vector2.ZERO:
			motion = event.relative
		if motion == Vector2.ZERO:
			return
		_cancel_reset()
		_azimuth_deg = wrapf(_azimuth_deg - motion.x * horizontal_sensitivity_deg, 0.0, 360.0)
		_elevation_deg = clampf(_elevation_deg + motion.y * vertical_sensitivity_deg,
				min_elevation_deg, maxf(min_elevation_deg, max_elevation_deg))
		_update_orbit_offset()
		get_viewport().set_input_as_handled()


func _cancel_reset() -> void:
	if _resetting:
		target_zoom_size = current_zoom_size
		_resetting = false


func _update_orbit_offset() -> void:
	var azimuth := deg_to_rad(_azimuth_deg)
	var elevation := deg_to_rad(_elevation_deg)
	var horizontal_radius := _orbit_radius * cos(elevation)
	_orbit_offset = Vector3(horizontal_radius * sin(azimuth), _orbit_radius * sin(elevation),
			horizontal_radius * cos(azimuth))


func _update_reset(delta: float) -> void:
	var weight := 1.0
	if is_finite(reset_half_life) and reset_half_life > 0.0:
		weight = 1.0 - exp(-log(2.0) * delta / reset_half_life)
	var turn := wrapf(_default_azimuth - _azimuth_deg, -180.0, 180.0)
	_azimuth_deg = wrapf(_azimuth_deg + turn * weight, 0.0, 360.0)
	_elevation_deg = lerpf(_elevation_deg, _default_elevation, weight)
	if (absf(turn * (1.0 - weight)) < 0.01 and absf(_elevation_deg - _default_elevation) < 0.01
			and current_zoom_size == target_zoom_size):
		_azimuth_deg = _default_azimuth
		_elevation_deg = _default_elevation
		_resetting = false
	_update_orbit_offset()


func _end_orbit_drag(restore_pointer := true) -> void:
	if not _orbit_dragging:
		return
	_orbit_dragging = false
	Input.mouse_mode = _previous_mouse_mode
	if restore_pointer and _previous_mouse_mode != Input.MOUSE_MODE_CAPTURED:
		get_viewport().warp_mouse(_drag_origin)


func _exit_tree() -> void:
	_end_orbit_drag(false)


func _process(delta: float) -> void:
	_update_zoom(delta)
	if _resetting:
		_update_reset(delta)
	var target_pose := _target_transform()
	var target := target_pose.origin
	if (not is_finite(follow_half_life) or follow_half_life <= 0.0
			or not is_finite(max_follow_lag) or max_follow_lag <= 0.0
			or not is_finite(teleport_threshold) or teleport_threshold <= 0.0
			or target.distance_to(_previous_target) > teleport_threshold):
		_smoothed_anchor = target
	else:
		var weight := 1.0 - exp(-log(2.0) * delta / follow_half_life)
		var next_anchor := _smoothed_anchor.lerp(target, weight)
		# Finish settling when the remaining step is too small for world-space precision.
		if delta > 0.0 and target == _previous_target and next_anchor == _smoothed_anchor:
			_smoothed_anchor = target
		else:
			_smoothed_anchor = target + (next_anchor - target).limit_length(max_follow_lag)

	_previous_target = target
	_place_camera(target_pose)


func _clamp_zoom(value: float) -> float:
	return clampf(value, min_zoom_size, maxf(min_zoom_size, max_zoom_size))


func _update_zoom(delta: float) -> void:
	target_zoom_size = _clamp_zoom(target_zoom_size)
	if current_zoom_size == target_zoom_size:
		return
	var weight := 1.0
	if zoom_half_life > 0.0:
		weight = 1.0 - exp(-log(2.0) * delta / zoom_half_life)
	current_zoom_size = _clamp_zoom(lerpf(current_zoom_size, target_zoom_size, weight))
	if absf(current_zoom_size - target_zoom_size) < 0.001:
		current_zoom_size = target_zoom_size
	size = current_zoom_size


func _target_transform() -> Transform3D:
	if ship.is_physics_interpolated_and_enabled():
		return ship.get_global_transform_interpolated()
	return ship.global_transform


func _place_camera(target_pose: Transform3D) -> void:
	var target := target_pose.origin
	var zoom_ratio := current_zoom_size / default_zoom_size
	requested_radius = _orbit_radius * zoom_ratio
	var eye := _smoothed_anchor + _orbit_offset * zoom_ratio
	var ray := eye - target
	if not ray.is_finite() or ray.is_zero_approx():
		_water_warning("Cannot aim along a zero or non-finite viewing ray.")
		return
	var up := Vector3.FORWARD if ray.x == 0.0 and ray.z == 0.0 else Vector3.UP
	var view := Basis.looking_at(-ray, up)
	if _bounds_dirty:
		_refresh_ship_bounds()
	# Project the ship-local box onto the world ray. The transpose includes scale.
	var local_axis := target_pose.basis.transposed() * view.z
	var support := _ship_bounds.get_support(local_axis).dot(local_axis)
	var safe_distance := support + near + ship_clearance
	if ray.length() < safe_distance:
		eye = target + view.z * (safe_distance + CLEARANCE_ROUNDING_MARGIN)
	var ceiling := _water_surface_bound()
	if is_finite(ceiling):
		if not is_finite(water_clearance) or water_clearance < 0.0:
			_water_warning("Water clearance must be finite and nonnegative.")
			return
		var half_extents := get_camera_projection().get_viewport_half_extents()
		if not half_extents.is_finite() or half_extents.x <= 0.0 or half_extents.y <= 0.0:
			_water_warning("The camera projection has no valid near-plane extents.")
			return
		var render_y := eye.y + h_offset * view.x.y + v_offset * view.y.y
		# A rectangle's lowest corner takes the downhill sign on each local axis.
		var half_span_y := absf(view.x.y) * half_extents.x + absf(view.y.y) * half_extents.y
		var corner_y := render_y - near * view.z.y - half_span_y
		var lift := ceiling + water_clearance - minf(eye.y, minf(render_y, corner_y))
		if not is_finite(lift):
			_water_warning("Camera or water clearance geometry is non-finite.")
			return
		if lift > 0.0:
			if view.z.y <= 0.0:
				_water_warning("The unsafe viewing ray cannot rise above the water.")
				return
			eye += view.z * ((lift + CLEARANCE_ROUNDING_MARGIN) / view.z.y)
			if not eye.is_finite():
				_water_warning("The required camera position is outside numeric range.")
				return
		_water_issue = ""
	global_transform = Transform3D(view, eye)


func _water_surface_bound() -> float:
	var provider := ship.get("ocean_provider") as WeatherController
	if provider != null:
		if not is_instance_valid(provider.clock):
			_water_warning("The ocean provider has no clock for water clearance.")
			return NAN
		var snapshot := provider.spectrum.get_snapshot(provider.clock.simulation_time_s)
		return SeaState.SEA_LEVEL_Y_M + snapshot.displacement_bound_m()
	var path: Variant = ship.get("ocean_path")
	var ocean: OceanWater
	if path is NodePath and not path.is_empty():
		ocean = ship.get_node_or_null(path) as OceanWater
	if ocean == null:
		_water_warning("No configured OceanWater; clearance is unknown.")
		return NAN
	var bound := ocean.get_surface_bound()
	if not is_finite(bound):
		_water_warning("Non-finite ocean displacement bound; clearance is unknown.")
		return NAN
	return bound


func _water_warning(reason: String) -> void:
	if reason != _water_issue:
		push_warning("ChaseCamera: " + reason)
		_water_issue = reason
