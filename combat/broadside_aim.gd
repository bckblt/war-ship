extends Node
## Player input produces a ship ID, a broadside and a world point on mean sea level.
## The projectile system decides how to reach that point.

const ChaseCamera := preload("res://ship/chase_camera.gd")
enum Broadside { PORT = -1, NONE = 0, STARBOARD = 1 }
enum State { INACTIVE, UI, NO_SURFACE, TOO_CLOSE, BOW, STERN, OUT_OF_RANGE, READY }

signal fire_requested(ship_id: StringName, side: Broadside, aim_point: Vector3)

@export_group("İskele")
@export_range(1.0, 85.0, 0.5, "degrees") var port_half_angle_deg := 25.0
@export_range(10.0, 500.0, 1.0, "suffix:m") var port_range_m := 60.0
@export_group("Sancak")
@export_range(1.0, 85.0, 0.5, "degrees") var starboard_half_angle_deg := 25.0
@export_range(10.0, 500.0, 1.0, "suffix:m") var starboard_range_m := 60.0

# Keep the inner edge just clear of the Corvette's 9.6 m beam.
const INNER_RADIUS_M := 6.0

var camera: ChaseCamera
var state := State.INACTIVE
var side := Broadside.NONE
var cursor := Vector2.ZERO
var origin := Vector3.ZERO
var starboard := Vector3.ZERO
var aim_point := Vector3.ZERO
var distance_m := 0.0
var _player: BaseShip
var _ocean: OceanWater
var _pointer_hidden := false


func setup(player: BaseShip, ocean: OceanWater) -> void:
	_player = player
	_ocean = ocean
	camera = player.get_node("ChaseCamera")
	get_window().focus_exited.connect(cancel)


func half_angle_rad(board: Broadside) -> float:
	return deg_to_rad(port_half_angle_deg if board == Broadside.PORT else starboard_half_angle_deg)


func range_m(board: Broadside) -> float:
	return port_range_m if board == Broadside.PORT else starboard_range_m


func cancel() -> void:
	state = State.INACTIVE
	side = Broadside.NONE
	_show_pointer()
	if is_instance_valid(camera):
		camera.orbit_blocked = false


func _show_pointer() -> void:
	if _pointer_hidden and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_pointer_hidden = false


func _exit_tree() -> void:
	cancel()


func _input(event: InputEvent) -> void:
	if state == State.INACTIVE:
		return
	# A release must end aiming even over a menu that consumes the event.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if not event.pressed or event.is_canceled():
			cancel()
	elif event is InputEventMouseMotion:
		cursor = event.position
		if (event.button_mask & MOUSE_BUTTON_MASK_RIGHT) == 0:
			cancel()


func _unhandled_input(event: InputEvent) -> void:
	# Only gameplay presses that have passed through the GUI can request fire.
	if not event is InputEventMouseButton or not event.pressed or event.is_canceled():
		return
	if not camera.is_current() or not get_viewport().get_visible_rect().has_point(event.position):
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		camera.orbit_blocked = true
	elif event.button_index != MOUSE_BUTTON_LEFT or state == State.INACTIVE:
		return
	get_viewport().set_input_as_handled()
	cursor = event.position
	_update_solution()
	if event.button_index == MOUSE_BUTTON_LEFT and state == State.READY:
		fire_requested.emit(_player.get_meta(&"combat_id"), side, aim_point)


func _process(_delta: float) -> void:
	if state == State.INACTIVE:
		return
	if not camera.is_current():
		cancel()
		return
	_update_solution()
	if state in [State.UI, State.NO_SURFACE]:
		_show_pointer()
	elif Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		_pointer_hidden = true


func _update_solution() -> void:
	origin = _player.global_position
	origin.y = _ocean.global_position.y
	# Ignore roll and pitch. Local +Z cross +Y gives the ship's -X starboard.
	var bow := ShipAxes.forward_of(_player.global_transform)
	bow.y = 0.0
	bow = bow.normalized()
	starboard = bow.cross(ShipAxes.UP)
	side = Broadside.NONE
	distance_m = 0.0
	aim_point = origin
	if get_viewport().gui_get_hovered_control() != null:
		state = State.UI
		return
	var plane := Plane(Vector3.UP, origin.y)
	var hit = plane.intersects_ray(camera.project_ray_origin(cursor), camera.project_ray_normal(cursor))
	if hit == null or not get_viewport().get_visible_rect().has_point(cursor):
		state = State.NO_SURFACE
		return
	aim_point = hit
	var offset := aim_point - origin
	distance_m = offset.length()
	state = classify(bow, offset)
	if state in [State.READY, State.OUT_OF_RANGE]:
		side = board_for(bow, offset)


# Both the mouse solution and AI use this ship-relative horizontal arc.
func board_for(bow: Vector3, offset: Vector3) -> Broadside:
	return Broadside.STARBOARD if offset.dot(bow.cross(ShipAxes.UP)) > 0.0 else Broadside.PORT


func classify(bow: Vector3, offset: Vector3) -> State:
	var distance := offset.length()
	if distance < INNER_RADIUS_M:
		return State.TOO_CLOSE
	var across := offset.dot(bow.cross(ShipAxes.UP))
	var along := offset.dot(bow)
	var candidate := board_for(bow, offset)
	if atan2(absf(along), absf(across)) > half_angle_rad(candidate) + 0.00001:
		return State.BOW if along >= 0.0 else State.STERN
	return State.READY if distance <= range_m(candidate) + 0.001 else State.OUT_OF_RANGE
