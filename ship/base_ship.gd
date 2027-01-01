class_name BaseShip
extends "res://ship/ship_buoyancy.gd"
## Asset-independent ship root. Tier scenes inherit BaseShip.tscn and supply geometry, collision, buoyancy
## markers, sail rig and physics config; shared scripts read only these exports and ShipAxes.

@export var physics_config: ShipPhysicsConfig
@export var sail_rig: SailRig
@export var sail_configs: SailConfigSet
@export var rudder_rig: RudderRig
## Set before spawning to enable sail, rudder and anchor controllers and passive wind alignment.
@export var sailing_controls_enabled := true
@export var wind_alignment_enabled := true
const ShipModifiers = preload("res://ship/ship_modifiers.gd")
var modifiers: ShipModifiers
var rudder_controller: RudderController
var rudder_animator: RudderAnimator
var sail_selector: SailSelector
var sail_controller: SailController
var sail_animator: SailAnimator
var sail_efficiency: SailEfficiency
var anchor_controller: AnchorController


func _ready() -> void:
	super._ready()
	if physics_config != null:
		angular_damp = 0.0 # replaced by explicit yaw / roll-pitch damping in _apply_yaw_drag
	if not sailing_controls_enabled:
		return
	rudder_controller = RudderController.new()
	rudder_controller.name = "RudderController"
	add_child(rudder_controller)
	rudder_controller.setup(physics_config)
	if rudder_rig != null:
		rudder_animator = RudderAnimator.new()
		rudder_animator.name = "RudderAnimator"
		add_child(rudder_animator)
		if not rudder_animator.setup(self, rudder_controller, rudder_rig):
			push_warning("RudderAnimator: rudder bone not found (%s)" % rudder_rig.rudder_bone)
		else:
			rudder_controller.pivot = rudder_animator.pivot_ship
			rudder_controller.blade_top_y = rudder_rig.blade_top_y
			rudder_controller.blade_bottom_y = rudder_rig.blade_bottom_y
			rudder_controller.has_blade = true
	if sail_configs != null and sail_rig != null:
		var t := physics_config.effective_transition_time() if physics_config else 3.0
		sail_controller = SailController.new()
		sail_controller.name = "SailController"
		add_child(sail_controller)
		sail_controller.setup(sail_rig, sail_configs, t)
		if physics_config != null:
			sail_efficiency = SailEfficiency.new()
			sail_efficiency.setup(sail_rig, sail_configs, physics_config)
		sail_selector = SailSelector.new()
		sail_selector.name = "SailSelector"
		add_child(sail_selector)
		sail_selector.setup(sail_controller)
		sail_animator = SailAnimator.new()
		sail_animator.name = "SailAnimator"
		add_child(sail_animator)
		if not sail_animator.setup(self, sail_controller):
			push_warning("SailAnimator: skeleton not found at %s" % sail_rig.skeleton_path)
	if physics_config != null:
		anchor_controller = AnchorController.new()
		anchor_controller.name = "AnchorController"
		add_child(anchor_controller)
		anchor_controller.setup(self, physics_config, sail_controller)
		modifiers = ShipModifiers.new(physics_config)
		modifiers.changed.connect(_refresh_sailing_modifiers)
		_refresh_sailing_modifiers()


# A single external helm (player input router or pilot) now issues the orders.
# Sail transitions and anchor forces keep their own physics updates.
func use_external_helm() -> void:
	sail_controller.set_process_unhandled_key_input(false)
	anchor_controller.set_process_unhandled_key_input(false)
	rudder_controller.set_physics_process(false)


func _refresh_sailing_modifiers() -> void:
	rudder_controller.acceleration_deg = modifiers.rudder_acceleration()
	anchor_controller.retrieval_duration = modifiers.anchor_duration()
	if sail_controller != null and sail_controller.config_set != null:
		sail_controller.duration = modifiers.sail_duration()


## Last sail aerodynamic result and summed world force (N), for diagnostics and future HUD.
var last_sail_result: SailEfficiency.Result
var last_sail_force := Vector3.ZERO
var last_sail_yaw_torque := 0.0
var sail_forces_enabled := true
var last_wind_speed := 0.0


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	last_hull_drag = Vector3.ZERO
	super._integrate_forces(state)
	if physics_config != null:
		_apply_yaw_drag(state)
		if sailing_controls_enabled:
			_apply_rudder_forces(state)
			if wind_alignment_enabled:
				_apply_wind_alignment(state)
		_apply_capsize(state)
		if anchor_controller != null:
			anchor_controller.apply(state)
	if sail_forces_enabled and sail_efficiency != null and sail_controller != null:
		_apply_sail_forces(state)


## Per-sail force at its centre of effort: 0.5 * rho * S * |wind|^2 * Cf * (forward, lateral) from SailEfficiency.
## True wind comes from WeatherManager; forces are applied through the physics state, never as velocity changes.
func _apply_sail_forces(state: PhysicsDirectBodyState3D) -> void:
	var weather: WeatherManager = ocean.weather if ocean != null else null
	if weather == null:
		return
	var origin := state.transform.origin
	var wind := weather.get_wind_velocity(Vector2(origin.x, origin.z))
	if wind.length() < physics_config.min_breeze:
		wind = (wind.normalized() if wind.length() > 0.0001 else Vector2.RIGHT) * physics_config.min_breeze
	var r := sail_efficiency.evaluate(wind, state.transform, sail_controller.angles, sail_controller.deployment)
	var q := 0.5 * physics_config.air_density * r.pressure * physics_config.thrust_coefficient * modifiers.thrust_scale()
	var total := Vector3.ZERO
	last_sail_yaw_torque = 0.0
	for i in sail_rig.sails.size():
		var sail := sail_rig.sails[i]
		var local_force := (ShipAxes.FORWARD * r.forward[i] + ShipAxes.STARBOARD * r.lateral[i]) * (q * sail.area)
		if local_force == Vector3.ZERO:
			continue
		var coe := sail.trim_transform(sail_controller.angles[i]) * sail.centre_of_effort
		var force := state.transform.basis * local_force
		state.apply_force(force, state.transform.basis * coe)
		last_sail_yaw_torque += (state.transform.basis * coe).cross(force).y
		total += force
	last_wind_speed = wind.length()
	last_sail_result = r
	last_sail_force = total


## Net horizontal hull drag (N) and yaw drag torque (N*m) of the last physics step, for diagnostics.
var last_hull_drag := Vector3.ZERO
var last_yaw_torque := 0.0


## Anisotropic resistance in the ship's horizontal axes (ShipAxes): per axis linear + quadratic in the water-relative
## velocity. This replaces the isotropic horizontal term of the base hull sample, so nothing is counted twice.
func _horizontal_hull_drag(ship_basis: Basis, velocity: Vector3, wetted_area: float) -> Vector3:
	if physics_config == null:
		return super._horizontal_hull_drag(ship_basis, velocity, wetted_area)
	var fwd := _flat(ship_basis * ShipAxes.FORWARD)
	var stbd := _flat(ship_basis * ShipAxes.STARBOARD)
	var vf := velocity.dot(fwd)
	var vs := velocity.dot(stbd)
	var pc := physics_config
	var ff := -(horizontal_drag_per_area * pc.longitudinal_drag + pc.longitudinal_quadratic * absf(vf)) * vf
	var fs := -(horizontal_drag_per_area * pc.lateral_drag + pc.lateral_quadratic * absf(vs)) * vs
	var f := (fwd * ff + stbd * fs) * wetted_area
	last_hull_drag += f
	return f


static func _flat(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length_squared() > 1e-8 else Vector3.ZERO


func _apply_yaw_drag(state: PhysicsDirectBodyState3D) -> void:
	var w := state.angular_velocity.y
	last_yaw_torque = -physics_config.yaw_drag * (physics_config.yaw_linear * w + physics_config.yaw_quadratic * absf(w) * w)
	state.apply_torque(Vector3.UP * last_yaw_torque)
	var inertia_tensor := state.inverse_inertia_tensor.inverse()
	var wv := state.angular_velocity
	var horizontal := Vector3(wv.x, 0.0, wv.z)
	var vertical := Vector3(0.0, wv.y, 0.0)
	state.apply_torque(-(inertia_tensor * (horizontal * physics_config.roll_pitch_damp + vertical * physics_config.yaw_damp)))


## Last rudder force (world, N), submerged fraction and water-relative flow at the blade, for diagnostics.
var last_rudder_force := Vector3.ZERO
var last_rudder_submerged := 0.0
var last_rudder_yaw_torque := 0.0
var rudder_forces_enabled := true


## Flat-plate rudder at the measured blade position. Water-relative flow includes angular motion and current, so
## reverse flow and rotation are handled by the same expression; with no flow there is no force (no steering assist).
## Blade normal n = S cos(d) + F sin(d); normal force = Cn * q * (w.n)|w.n| along n, plus profile drag along the flow.
func _apply_rudder_forces(state: PhysicsDirectBodyState3D) -> void:
	last_rudder_force = Vector3.ZERO
	last_rudder_submerged = 0.0
	var rc := rudder_controller
	if not rudder_forces_enabled or rc == null or not rc.has_blade or ocean == null:
		return
	var pc := physics_config
	var ship_basis := state.transform.basis
	var world_point := state.transform * rc.pivot
	var time := ocean.physics_time(state.step)
	var water_y := _surface_height_at(world_point, time)
	var bottom := (state.transform * Vector3(rc.pivot.x, rc.blade_bottom_y, rc.pivot.z)).y
	var top := (state.transform * Vector3(rc.pivot.x, rc.blade_top_y, rc.pivot.z)).y
	var frac := clampf((water_y - bottom) / maxf(top - bottom, 0.001), 0.0, 1.0)
	last_rudder_submerged = frac
	if frac <= 0.0:
		return
	var depth_mid := (minf(water_y, top) + bottom) * 0.5
	var point := Vector3(world_point.x, depth_mid, world_point.z)
	var offset := point - state.transform.origin
	var flow := _current_at(point, time) - state.get_velocity_at_local_position(offset)
	flow.y = 0.0
	var fwd := _flat(ship_basis * ShipAxes.FORWARD)
	var stbd := _flat(ship_basis * ShipAxes.STARBOARD)
	var d := rc.angle_rad()
	var n := stbd * cos(d) + fwd * sin(d)
	var area := pc.rudder_area * frac
	var q := 0.5 * pc.water_density * area
	var wn := flow.dot(n)
	var force := n * (modifiers.turning_coefficient() * q * wn * absf(wn)) + flow * (pc.rudder_drag * q * flow.length())
	state.apply_force(force, offset)
	last_rudder_force = force
	last_rudder_yaw_torque = offset.cross(force).y


## Passive stern-to-wind alignment diagnostics.
var weathervane_active := false ## speed-hysteresis latch
var weathervane_weight := 0.0 ## smoothed activation 0..1
var last_weathervane_torque := 0.0


## Recovery torque for stationary or stalled ships: bow turns downwind (stern to the incoming wind). Torque is
## gain * wind pressure * windage area * arm * sin(error) with extra yaw damping, only through apply_torque.
## A latch with speed hysteresis and a ramped weight gives smooth on/off; it is inactive during normal sailing.
func _apply_wind_alignment(state: PhysicsDirectBodyState3D) -> void:
	var pc := physics_config
	last_weathervane_torque = 0.0
	var weather: WeatherManager = ocean.weather if ocean != null else null
	if weather == null or pc.weathervane_torque <= 0.0:
		return
	var vel := state.linear_velocity
	var speed := Vector2(vel.x, vel.z).length()
	var thrust := (global_transform.basis.inverse() * last_sail_force).dot(ShipAxes.FORWARD)
	var viable := thrust >= pc.weathervane_thrust_threshold
	if weathervane_active and (speed > pc.weathervane_speed_off or viable):
		weathervane_active = false
	elif not weathervane_active and speed < pc.weathervane_speed_on and not viable:
		weathervane_active = true
	weathervane_weight = move_toward(weathervane_weight, 1.0 if weathervane_active else 0.0, state.step / maxf(pc.weathervane_blend_time, 0.01))
	if weathervane_weight <= 0.0:
		return
	var w := smoothstep(0.0, 1.0, weathervane_weight)
	var origin := state.transform.origin
	var wind := weather.get_wind_velocity(Vector2(origin.x, origin.z))
	if wind.length() < pc.min_breeze:
		wind = (wind.normalized() if wind.length() > 0.0001 else Vector2.RIGHT) * pc.min_breeze
	var stbd := _flat(state.transform.basis * ShipAxes.STARBOARD)
	var wdir := Vector2(wind.x, wind.y).normalized()
	# bow should point along the wind velocity: err > 0 means the wind direction lies to starboard of the bow
	var s := wdir.x * stbd.x + wdir.y * stbd.z
	var yaw_sign := -1.0 ## starboard is a negative rotation about +Y
	var q := 0.5 * pc.air_density * wind.length_squared()
	var torque := pc.weathervane_torque * q * pc.weathervane_area * pc.weathervane_arm * s * yaw_sign
	torque -= pc.weathervane_damping * state.angular_velocity.y
	last_weathervane_torque = torque * w
	state.apply_torque(Vector3.UP * last_weathervane_torque)


## Heel / capsize state. `capsized` latches once tilt passes the irreversible threshold (hook for sinking).
var tilt_deg := 0.0 ## total angle between ship up and world up
var heel_deg := 0.0 ## signed roll about the ship forward axis, positive to starboard
var capsize_critical := false
var capsized := false
var capsize_protected := true
var protection_weight := 1.0
var last_righting_torque := Vector3.ZERO


## Sailing is incorrect when significant sail force is reverse or mostly lateral (ship-local).
func is_sailing_incorrect() -> bool:
	var f := global_transform.basis.inverse() * last_sail_force
	var fwd := f.dot(ShipAxes.FORWARD)
	var lat := absf(f.dot(ShipAxes.STARBOARD))
	if last_sail_force.length() < physics_config.capsize_force_threshold:
		return false
	return fwd < 0.0 or lat > physics_config.capsize_lateral_ratio * fwd


## Natural heel is untouched. While protected, a smooth corrective torque (fading in with tilt, plus roll damping)
## is added through apply_torque, never a rotation clamp. Unprotected = tier <= capsize_max_tier, strong wind and
## incorrect sailing. Protection is lost for good once tilt exceeds the irreversible threshold.
func _apply_capsize(state: PhysicsDirectBodyState3D) -> void:
	var pc := physics_config
	last_righting_torque = Vector3.ZERO
	var up := state.transform.basis * ShipAxes.UP
	var fwd := state.transform.basis * ShipAxes.FORWARD
	tilt_deg = rad_to_deg(up.angle_to(Vector3.UP))
	heel_deg = rad_to_deg(asin(clampf(-(state.transform.basis * ShipAxes.STARBOARD).y, -1.0, 1.0)))
	capsize_critical = tilt_deg >= pc.capsize_critical_heel_deg
	if tilt_deg >= pc.capsize_irreversible_heel_deg and pc.can_capsize():
		capsized = true
	# Targeting fully furled ends the vulnerability while the sails are still easing off.
	var closing := sail_controller != null and sail_controller.targets_fully_furled()
	var vulnerable := pc.can_capsize() and not closing and last_wind_speed >= pc.capsize_wind_speed and is_sailing_incorrect()
	capsize_protected = not vulnerable and not capsized
	protection_weight = move_toward(protection_weight, 1.0 if capsize_protected else 0.0, state.step / maxf(pc.protection_blend_time, 0.01))
	var axis := up.cross(Vector3.UP)
	var axis_ok := axis.length_squared() > 1e-10 and tilt_deg > 0.01
	if axis_ok:
		axis = axis.normalized()
	# Stability loss: the righting lever fades with heel while unprotected (a smooth GZ curve, no tipping push).
	var loss_weight := 1.0 - smoothstep(0.0, 1.0, protection_weight)
	if axis_ok and loss_weight > 0.0 and not capsize_protected:
		var loss := smoothstep(pc.stability_loss_onset_deg, pc.capsize_vanishing_deg, tilt_deg) * loss_weight
		last_righting_torque = -axis * (pc.stability_loss_stiffness * loss * sin(deg_to_rad(minf(tilt_deg, 90.0))))
		state.apply_torque(last_righting_torque)
	if protection_weight <= 0.0 or tilt_deg < 0.01:
		return
	if not axis_ok:
		return
	var w := smoothstep(0.0, 1.0, protection_weight)
	var onset := smoothstep(pc.righting_onset_deg, pc.capsize_critical_heel_deg, tilt_deg)
	var torque := axis * (pc.righting_stiffness * onset * sin(deg_to_rad(minf(tilt_deg, 90.0))))
	if fwd != Vector3.ZERO:
		torque -= fwd.normalized() * (pc.righting_damping * state.angular_velocity.dot(fwd.normalized()) * onset)
	last_righting_torque = torque * w
	state.apply_torque(last_righting_torque)
