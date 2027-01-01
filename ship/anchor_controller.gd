class_name AnchorController
extends Node
## Shared anchor state machine and chain restraint. X toggles. Deploying needs fully closed sails; sails stay locked
## until retrieval or loss. The anchor sits at a fixed world point; a chain of limited length pulls on the
## hawse through apply_force only (no position or velocity changes), so swinging and wave motion stay physical.

enum State { STOWED, RELEASING, DESCENDING, HOLDING, RETRIEVING, LOST }

signal state_changed(state: int)

var config: ShipPhysicsConfig
var sail_controller: SailController
var state := State.STOWED
var state_time := 0.0
var anchor_point := Vector3.ZERO ## world XZ of the seabed anchor
var chain_length := 0.0
var hold_weight := 0.0 ## 0..1 holding strength factor
var tension := 0.0 ## N, last chain tension
var last_force := Vector3.ZERO
var retrieval_duration := 10.0 ## Effective duration for the next retrieval.
var active_retrieval_duration := 0.0
var _retrieve_start_length := 0.0
var _ship: RigidBody3D


func setup(ship: RigidBody3D, p_config: ShipPhysicsConfig, sails: SailController) -> void:
	_ship = ship
	config = p_config
	retrieval_duration = config.effective_anchor_retrieval_time()
	sail_controller = sails
	if sail_controller != null:
		sail_controller.external_lock = Callable(self, "sails_locked")


func sails_locked() -> bool:
	return state != State.STOWED and state != State.LOST


func hawse_world() -> Vector3:
	return _ship.global_transform * config.anchor_hawse_offset


func _sails_open() -> bool:
	for d in sail_controller.deployment:
		if d > 0.001:
			return true
	return false


func sails_furled() -> bool:
	return sail_controller == null or (
		not sail_controller.transitioning and sail_controller.targets_fully_furled() and not _sails_open()
	)


func toggle() -> bool:
	if state == State.STOWED:
		if not sails_furled():
			return false
		var p := hawse_world()
		anchor_point = Vector3(p.x, 0.0, p.z)
		chain_length = config.anchor_chain_length
		_enter(State.RELEASING)
		return true
	if state == State.HOLDING:
		active_retrieval_duration = retrieval_duration
		_retrieve_start_length = chain_length
		_enter(State.RETRIEVING)
		return true
	return false


func start_without_anchor() -> void:
	if state == State.STOWED:
		_enter(State.LOST)


func cut_chain() -> bool:
	if state != State.HOLDING:
		return false
	# Drop the restraint without writing to the rigid body or its velocities.
	chain_length = 0.0
	hold_weight = 0.0
	tension = 0.0
	last_force = Vector3.ZERO
	_enter(State.LOST)
	return true


func _enter(s: State) -> void:
	state = s
	state_time = 0.0
	state_changed.emit(s)


func _unhandled_key_input(event: InputEvent) -> void:
	var e := event as InputEventKey
	if e != null and e.pressed and not e.echo and e.physical_keycode == KEY_X and toggle():
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if config == null:
		return
	state_time += delta
	match state:
		State.RELEASING:
			if state_time >= config.anchor_release_time:
				_enter(State.DESCENDING)
		State.DESCENDING:
			# The anchor bites progressively as it reaches the bottom.
			hold_weight = smoothstep(0.0, 1.0, state_time / maxf(config.anchor_descent_time, 0.01))
			if state_time >= config.anchor_descent_time:
				hold_weight = 1.0
				_enter(State.HOLDING)
		State.RETRIEVING:
			var k := clampf(state_time / maxf(active_retrieval_duration, 0.01), 0.0, 1.0)
			hold_weight = 1.0 - smoothstep(0.0, 0.5, k)
			chain_length = lerpf(_retrieve_start_length, 0.0, k)
			if k >= 1.0:
				hold_weight = 0.0
				tension = 0.0
				_enter(State.STOWED)
		_:
			pass
	if state == State.RELEASING or state == State.STOWED:
		hold_weight = 0.0


## Chain acts only when taut: spring on the stretch past the chain length plus damping of outward motion.
func apply(physics_state: PhysicsDirectBodyState3D) -> void:
	last_force = Vector3.ZERO
	tension = 0.0
	if hold_weight <= 0.0 or config == null:
		return
	var offset := physics_state.transform.basis * config.anchor_hawse_offset
	var p := physics_state.transform.origin + offset
	var to_anchor := Vector3(anchor_point.x - p.x, 0.0, anchor_point.z - p.z)
	var dist := to_anchor.length()
	var stretch := dist - chain_length
	if stretch <= 0.0 or dist < 0.001:
		return
	var dir := to_anchor / dist
	var outward := -physics_state.get_velocity_at_local_position(offset).dot(dir)
	var t := config.anchor_holding_stiffness * stretch + config.anchor_holding_damping * maxf(outward, 0.0)
	t = minf(t, config.anchor_max_tension) * hold_weight
	tension = t
	last_force = dir * t
	physics_state.apply_force(last_force, offset)
