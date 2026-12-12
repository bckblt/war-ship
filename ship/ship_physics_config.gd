class_name ShipPhysicsConfig
extends Resource
## Data-only physics parameters for one ship. Shared algorithms read this resource; no movement logic lives here.
## Numeric values are initial estimates to be calibrated in Phase 4.04+ tests. Mass, buoyancy and collision stay in the scene.

enum CapsizePolicy { PROTECTED_WHEN_CORRECT, NEVER }

const LEVELS_PER_TIER := 5
const SAIL_KEYS := 6

@export_group("Progression")
@export_range(1, 5) var tier := 3
## Global level (1-based); tier N spans levels (N-1)*5+1 .. N*5.
@export_range(1, 25) var level := 11:
	set(v):
		level = clampi(v, 1, 25)
@export var display_name := ""

@export_group("Sails")
@export var sail_area := 400.0 ## m^2 total deployed area (calibrated in 4.02+)
@export var air_density := 1.225 ## kg/m^3
@export var thrust_coefficient := 1.0 ## aerodynamic force coefficient applied to every sail (F = 0.5 rho S v^2 Cf x efficiency)
## Sail-force scale at rest relative to the water. Eases to 1.0 at 3 m/s.
@export_range(0.0, 2.0, 0.01, "or_greater") var low_speed_sail_force_multiplier := 1.0
## Additional forward force as a fraction of the first group's positive drive, by forward water speed (m/s).
@export var stage_one_forward_drive: Curve
## Peak thrust factor per key 1..6 (key 4 closed = 0), index = key - 1.
@export var key_thrust_scale := PackedFloat32Array([1.0, 0.65, 0.65, 0.0, 1.0, 1.0])
## Ideal wind bearing per key in degrees (0 = ahead, + starboard); NAN for closed.
@export var key_ideal_bearing_deg := PackedFloat32Array([180.0, 45.0, -45.0, NAN, 135.0, -135.0])
@export var effective_half_range_deg := Vector2(30.0, 60.0)
@export var lateral_force_coefficient := 0.5
@export_group("Sail efficiency")
@export var efficiency_width_forward_deg := 45.0 ## half-width of the efficiency curve for forward-quarter keys (zero at 0 and 90 deg)
@export var efficiency_width_aft_deg := 60.0 ## half-width for aft keys
@export var wrong_set_drag_coefficient := 0.35 ## signed push along the wind from off-ideal deployed sails (reverse thrust)
@export var forward_gate_end_deg := 120.0 ## propulsion gate: 0 at 90 deg bearing, 1 from here aft
@export_group("Sails")
@export var min_breeze := 2.0 ## m/s always-present minimum wind
@export var sail_transition_time := 3.0

@export_group("Hull drag")
## Linear terms are multiples of ShipBuoyancy.horizontal_drag_per_area; quadratic terms are N*s^2/m^4 of wetted area.
@export var longitudinal_drag := 0.1
@export var lateral_drag := 12.0 ## must exceed longitudinal_drag (keel / hull side area)
@export var longitudinal_quadratic := 4.0
@export var lateral_quadratic := 40.0
@export var yaw_damp := 0.5 ## 1/s, inertia-scaled damping of yaw rate (replaces the rigid-body angular damp on the vertical axis)
@export var roll_pitch_damp := 0.5 ## 1/s, inertia-scaled damping of roll and pitch rates
@export var yaw_drag := 1.0 ## multiplier of the explicit yaw terms below (point-velocity drag adds yaw resistance via lever arms)
@export var yaw_linear := 1.0e6 ## N*m*s/rad
@export var yaw_quadratic := 5.0e6 ## N*m*s^2/rad^2
@export_group("Passive wind alignment")
@export var weathervane_torque := 1.0 ## gain of the stern-to-wind recovery torque (0 disables)
@export var weathervane_area := 300.0 ## m^2 effective windage area
@export var weathervane_arm := 15.0 ## m lever arm of the windage centre
@export var weathervane_damping := 3.0e6 ## N*m*s/rad yaw damping while active (prevents oscillation)
@export var weathervane_speed_on := 0.6 ## m/s: below this the assistance latches on
@export var weathervane_speed_off := 1.2 ## m/s: above this it latches off (normal sailing)
@export var weathervane_thrust_threshold := 5000.0 ## N: forward sail thrust at or above this means the ship is not stalled
@export var weathervane_blend_time := 2.0 ## s for the activation weight to ramp 0..1


@export_group("Rudder")
@export var rudder_area := 4.0 ## m^2 submerged
@export var rudder_max_angle_deg := 35.0
@export var rudder_acceleration_deg := 40.0 ## deg/s^2 while held
@export var rudder_max_rate_deg := 25.0
@export var rudder_drag := 0.5 ## profile drag coefficient
@export var rudder_normal_coefficient := 2.0 ## flat-plate normal force coefficient
@export var water_density := 1025.0 ## kg/m^3

@export_group("Heel and capsizing")
@export var capsize_policy := CapsizePolicy.PROTECTED_WHEN_CORRECT
@export var capsize_critical_heel_deg := 60.0
@export var capsize_irreversible_heel_deg := 75.0
@export var capsize_max_tier := 3 ## tiers above this can never capsize
@export var capsize_wind_speed := 18.0 ## m/s: wind at or above this counts as strong
@export var capsize_lateral_ratio := 0.6 ## sailing is incorrect when |lateral| > ratio * forward, or forward is reverse
@export var capsize_force_threshold := 5000.0 ## N: below this total sail force sailing is never incorrect
@export var capsize_vanishing_deg := 35.0 ## unprotected: stability fades beyond this tilt (heel then grows on its own)
@export var stability_loss_stiffness := 1.2e7 ## N*m/rad: unprotected stability loss; cancels then reverses the righting lever with heel (smooth GZ curve)
@export var stability_loss_onset_deg := 15.0 ## unprotected: stability starts fading here
@export var righting_stiffness := 6.0e7 ## N*m/rad protection torque gain
@export var righting_damping := 3.0e7 ## N*m*s/rad roll damping while protected
@export var guidance_min_drive := 0.2 ## HUD: best rig drive (0..1 of rig area) below this counts as a dead zone
@export var righting_onset_deg := 15.0 ## protection fades in from here to the critical heel
@export var protection_blend_time := 1.5 ## s to ramp protection on/off

@export_group("Anchor")
@export var anchor_release_time := 3.0
@export var anchor_descent_time := 3.0
@export var anchor_retrieval_time := 10.0
@export var anchor_hawse_offset := Vector3(0, 2, 10) ## ship-local chain attachment (set per asset)
@export var anchor_chain_length := 30.0 ## m of horizontal slack radius before the chain goes taut
@export var anchor_holding_stiffness := 2.0e5 ## N/m of chain stretch
@export var anchor_holding_damping := 3.0e5 ## N*s/m, resists outward motion only while taut
@export var anchor_max_tension := 3.0e6 ## N, holding strength (anchor drags beyond it)

@export_group("Modifiers (future loot and damage)")
@export var thrust_multiplier := 1.0
@export var acceleration_multiplier := 1.0
@export var maneuverability_multiplier := 1.0
@export var sail_transition_multiplier := 1.0
@export var anchor_retrieval_multiplier := 1.0
@export_range(0.0, 1.0) var sail_condition := 1.0 ## 1 = undamaged; scales thrust
@export_range(0.0, 1.0) var hull_health := 1.0
@export_range(0.0, 1.0) var hull_critical_threshold := 0.25 ## movement affected only below this


func level_in_tier() -> int:
	return (level - 1) % LEVELS_PER_TIER + 1


func is_level_valid() -> bool:
	return (tier - 1) * LEVELS_PER_TIER < level and level <= tier * LEVELS_PER_TIER


func anchor_deploy_time() -> float:
	return anchor_release_time + anchor_descent_time


func effective_transition_time() -> float:
	return sail_transition_time * sail_transition_multiplier


func effective_anchor_retrieval_time() -> float:
	return anchor_retrieval_time * anchor_retrieval_multiplier


func thrust_scale() -> float:
	return thrust_multiplier * sail_condition


func can_capsize() -> bool:
	return capsize_policy != CapsizePolicy.NEVER and tier <= capsize_max_tier


func hull_affects_movement() -> bool:
	return hull_health < hull_critical_threshold
