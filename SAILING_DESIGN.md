# SAILING_DESIGN.md — Phase 4 canonical specification

Status: Phase 4.01B (requirements approved). Nothing in this document is implemented yet.
Scope: sailing propulsion, steering and heel for the existing pirate pinnace on the production ocean
(`PROJECT_CHECKPOINT.md`: FFT ocean, WeatherManager, regional wind, OceanCurrentManager, ShipBuoyancy).

> The approved sailing requirements were supplied in Phase 4.01B and are recorded in section 4 (canonical).

## 1. Source asset audit

Audited headlessly (no game run, no visual analysis) from `assets/pirate_ship/model/ship_pinnace_1k.fbx`
as instanced in `main.tscn` (`ShipBody/PirateShip`, scale 1, offset (0, 0.2, −2)). Originals are untouched.

| Item | Finding |
|---|---|
| Hierarchy | `ship_pinnace_1k > rig_ship_pinnace` (rotation −90° X, scale **100**) `> Skeleton3D` + 4 anchor-line meshes outside the skeleton. |
| Meshes | 57 `MeshInstance3D` (54 populated, per camera notes). 31 are sails, the rest hull, deck, interior, details, aft, masts, bowsprit, rudder, anchors, rigging. All skeleton meshes are **skinned**. |
| Skeleton | **985 bones**, max depth 6, 183 direct children of `def_root`. No `AnimationPlayer`. |
| Bone groups | ~271 sail, ~223 rope, ~110 pulley, ~32 anchor, 4 rudder, ~345 other. `def_*` deform bones plus `ctrl_*` control bones. |
| Missing bones | **No mast, yard, boom or gaff bones.** Sails are driven only by per-sail chains (`def_<sail>`, `.L`, `.R`, `_end`, `_susp`, `_attach`, rope/pulley helpers), all parented to `def_root`. |
| Sails | Sail sets: foremast (course, topsail, topgallant), mainmast (course, topsail/main, topgallant), mizzen (course, topsail, topgallant), spritsail. Each sail ships as separate `*_top` (gathered/furled) and `*_down` (set) meshes. Rigging meshes exist per sail (`geo_ship_pinnace_rigging_*`). |
| Rudder | Mesh `geo_ship_pinnace_rudder` (174 verts). Bones `def_rudder` → `def_rudder_end` (child offset 1 m) and `ctrl_rudder`. `def_rudder` rest ≈ (0, 2.25, −15.39) m in rig space (≈ 17.4 m from the ShipBody origin once the −2 m model offset is applied). Pivot is on the rudder stock axis (Y after import); length ≈ 5 m. |
| Units | Bone rests and AABBs are in file units (cm→×100 by the rig scale). Raw mesh AABBs are bind-pose and not usable for sail areas without the rig transform. |
| Naming | Inconsistent (`GEO_` upper case, `sailsmain_course_top`, `fore_topgallant_down_001`, `spritsail.rope.R` vs `_rope.L`). |

### Orientation (verified, Phase 4.01A)
Transformed bone positions in ShipBody-local space: rudder (0, 2.45, −17.39), bowsprit mesh centre z ≈ +13, anchors/catheads z ≈ +8.8, mizzen z ≈ −13.4. **Bow = +Z, stern = −Z, starboard = −X, up = +Y.** Single source: `ship/ship_axes.gd` (`ShipAxes.FORWARD`). `ship_controller.gd` and `ShipWake` were −Z-based and now use it; asset, camera, collision and buoyancy are unchanged. Phase 4 code must use `ShipAxes`.

## 2. Asset limitations

1. No rigid, rotatable yards/booms/masts: sail trim cannot be shown by rotating one node per sail.
2. 985 flat bones; far too many for runtime control and per-frame CPU skin updates are not budgeted.
3. Sails are set/furled by **mesh swapping**, not by blendshapes or animation; there is no continuous reefing.
4. Rudder is one bone with no tiller/wheel link.
5. No named sail-force reference points (centre of effort), mast heights, or sail areas as data.
6. Sail meshes are single-sided thin sheets with 400–1300 verts; no cloth/billow shape keys.
7. The mesh, collider and camera cache (`chase_camera.gd`) assume a fixed set of populated mesh instances
   (bounds cache must be rebuilt if meshes are swapped or hidden).
8. No LODs.

## 3. Required rigging changes (derived assets only)

Never edit the original FBX or `source_archive.zip`. Create derived files under `assets/pirate_ship/sailing/`:

- `pirate_pinnace_sailing.tscn`: inherited scene wrapping the original instance.
- `sailing_rig.tres` (resource): per-sail data (name, mast, area m², centre of effort local position, max trim
  angle, mesh set/furled names, reef level mapping).
- Empty `Node3D` pivots (not bones) parented to `ShipBody`: `Mast_Fore`, `Mast_Main`, `Mast_Mizzen`, `Sprit`,
  one `Yard_<sail>` per sail at its yard height, and `RudderPivot` at the `def_rudder` position.
- Visual: rotate yard pivots for trim; swap `_down`/`_top` meshes per reef level; drive the `def_rudder` bone
  (or rudder mesh node) from the rudder angle. Mesh instances stay skinned to the original skeleton.
- Optional Phase 4.x: Blender re-export adding yard bones and shape keys. Out of scope for now.

## 4. Approved requirements (canonical)

Source: user-approved design (Phase 4.01B). Numeric values are calibrated by focused tests in later steps; nothing is hardcoded to asset geometry.

### 4.1 Sail configurations
Sail count and grouping are **asset-specific**, defined by a `SailRig` resource (`ship/sailing/`: `SailRig`, `SailGroupDef`, `SailDef`). The approved reference rig has 8 sails in 5 groups (three masts × 2 sails, one forward, one aft); **the pinnace uses 10 sails in 4 groups** (sprit 1, foremast 3, mainmast 3, mizzenmast 3), `assets/pirate_ship/sailing/pinnace_sail_rig.tres`. Keys 1–6 select a configuration applied to all sails of the rig; force code iterates `rig.sails` and never assumes a count. Wind bearing is relative to the bow (`ShipAxes.FORWARD`): 0° ahead, positive = starboard (−X).

| Key | Ideal bearing | Peak thrust |
|---|---|---|
| 1 | 180° | 100% |
| 2 | +45° | Reduced |
| 3 | −45° | Reduced |
| 4 | Closed | 0% |
| 5 | +135° | 100% |
| 6 | −135° | 100% |

- Forward-quarter effective range 30–60° either side; peak at the ideal bearing, gradual (smooth curve) falloff away from it.
- No useful forward propulsion at 0° or ±90°; no direct upwind sailing, tacking required.
- All deployed sails fully open; no reefing. Exact rig angles are calibrated per asset.
- Transition 3 s, matching animation and input lock. Forces use the instantaneous sail angles. Key 4 overrides any transition and starts emergency closing.
- Spawn in configuration 4 (closed).

### 4.2 Movement
- True local wind from `WeatherManager.get_wind_velocity(xz)`; aerodynamic force ∝ wind speed². A minimum natural breeze is always present.
- Physical acceleration, inertia, anisotropic hull drag (low forward, high lateral), lateral drift, reverse movement and applied torques via `apply_force`/`apply_torque`. No fixed maximum speed, no velocity overrides, no automatic course correction while sailing normally.
- Wrong sail selection may give reverse thrust, lateral force and dangerous heel.
- Closed or stalled ships gradually align the stern toward the incoming wind via a wind-dependent recovery torque, independent of rudder angle. No direct rotation.

### 4.3 Rudder
- A/D: angular rate accelerates while held; angle is retained on release; max ±35°; no auto-centring or reset key.
- Force from water-relative flow (hull velocity minus `OceanCurrentManager.get_velocity`) and submerged rudder area. Sharp turns add drag. Heel and turning torque are physical.

### 4.4 Capsizing
- Correct sailing is protected against capsizing. Tiers 1–3 can capsize in strong wind with incorrect sailing; tiers 4–5 cannot.
- Emergency closing (key 4) permits recovery before a critical threshold; past the irreversible threshold, sinking begins.
- No risk indicator or warning in the HUD.

### 4.5 Anchor
- X toggles. Requires fully closed sails; sails are locked until retrieval completes.
- Deploy: 3 s release + 3 s descent. Retrieve: 10 s.
- Physical gradual restraint (force toward the anchor point, no position override), natural swing and preserved wave motion.

### 4.6 Visuals and HUD
- GPU sail deformation (shader): inflation, flutter, flapping at wrong angles. No cloth simulation.
- HUD: six sail icons, active configuration, transition progress, lock state; wind direction, strength and relative bearing (no recommended-sail indicator); speed in knots, compass heading, rudder angle, animated helm.
- Existing independent camera is preserved.

### 4.7 Progression and damage (design only; not implemented in Phase 4)
- Shared algorithms, per-ship physics parameter resources. Five levels per tier. Loot-based, player-selected upgrades, no XP. Hooks for thrust, acceleration, maneuverability, sail transition time and anchor retrieval time.
- Sail damage gradually reduces thrust. Hull damage affects movement only below a critical health threshold.
- Collision damage from impact speed, angle and mass; minor contacts cause none.
- Out of scope now: loot, progression, combat, networking.

### 4.8 Constraints
Preserve ocean, buoyancy, camera and original assets. 60 FPS target. Extensible across ship tiers through a `ShipSailingProfile` resource.

## 5. Force model (implementation plan)

- `A = W(xz) − v_ship` (apparent wind). Per sail group, bearing β of the relative wind from the bow; thrust factor `T(β)` = smooth bump around the key's ideal bearing (± range 30–60°), zero at 0° and ±90°, scaled per key (keys 1/5/6 = 1.0, keys 2/3 reduced). Force `F = ½ ρ |A|² S · T(β) · (state factor)` along the sail-normal-derived drive direction, with lateral and reverse components when the sail is wrongly set, applied at each group's centre of effort (so heel emerges from buoyancy).
- State factor follows the instantaneous sail angle during the 3 s transition.
- Rudder/keel: foil force `½ ρ_w v² S_r CL(δ)` at `RudderPivot` from water-relative velocity; hull drag anisotropy extends `ship_buoyancy.gd`.
- Weathervane recovery torque when closed/stalled: `τ ∝ |A|² · sin(angle between stern and incoming wind)` .
- Anchor: spring-damper restraint to the anchor point after descent.
- `SailingController` (child of ShipBody) owns input, state machine, forces; `ShipBuoyancy` remains the single owner of hydrostatics. `ship_controller.gd` is not used.

## 6. Required rigging changes (derived assets only)
See section 3. Additional: a `sail_deform.gdshader` (inflation, flutter, flap uniforms per sail) applied to derived material overrides; helm mesh/pivot for the animated wheel; an `AnchorPivot`.

## 7. Performance, determinism, validation
- ≤ 0.1 ms CPU per ship per tick, 60 Hz, no per-frame allocations, deterministic inputs (WeatherManager simulation time).
- Validation: zero thrust at 0°/±90°; peak at ideal bearings; tacking possible, no direct upwind progress; closed ship weathervanes stern-to-wind; rudder retains angle; anchor timings 3+3 s / 10 s; wrong sail in storm heels, correct sail does not capsize; calm/no-current drift zero; Hs 2 m flotation unchanged; no errors.

## 8. Roadmap

| Step | Deliverable |
|---|---|
| 4.01 / 4.01A / 4.01B | Audit, verified orientation, approved requirements (this file). |
| 4.02 / 4.03B | `ShipPhysicsConfig`; sail rig resources and pivots for the pinnace (done). |
| 4.03 | Derived sailing scene, pivots, sail mesh states, rudder/helm visuals. |
| 4.04 | Sail force model, key states, transitions. |
| 4.05 | Rudder, drag anisotropy, heel, weathervane, capsize thresholds. |
| 4.06 | Anchor, HUD, sail deformation shader. |
| 4.07 | Calibration tests, performance and regression validation. |

## 9. Sail geometry audit (Phase 4.03A)

Rest-pose skinned vertices transformed to ShipBody-local space (headless; assets unmodified). Areas are one-sided sheet areas.
Of the 30 `*sail*` meshes, **10 are deployed sails (`_down`), 10 furled (`_top`), 9 rigging, 1 mislabeled** (`fore_topgallant_down_001`: weighted to `def_main_control_top_short`, area 0 — a rope, not a sail).

| Mast (z) | Sail | Deployed y-range | Area m² | Furled variant | Yard/attach pivot (y) |
|---|---|---|---|---|---|
| Sprit (+16) | spritsail | 3.7–6.6 | 21 | yes | attach y 7.0–7.7, z 13.5–16.3 |
| Fore (+7.5) | course | 7.7–11.0 | 28 | yes | attach y 11.0 |
| Fore | topsail | 5.0–17.0 (z −2.7…9.6, contaminated by pulley weights) | 45* | yes | attach y 16.9 |
| Fore | topgallant | 12.8–21.0 | 23 | yes | susp y 21.9 |
| Main (−3.6) | course | 5.7–11.8 | 39 | yes | susp y 14.3 |
| Main | "main" (topsail) | 12.0–18.5 | 59 | yes | susp y 20.0 |
| Main | topgallant | 18.8–24.2 | 34 | yes | — |
| Mizzen (−13.4) | course | 9.1–12.3 | 28 | yes | susp y 14.3 |
| Mizzen | topsail | 13.1–18.1 | 36 | yes | susp y 19.3 |
| Mizzen | topgallant | 18.2–21.8 | 19 | yes | susp y 22.7–25.1 |

Total deployed ≈ 332 m² (*fore topsail uncertain). Sails are ~7–9 m wide, centred on x = 0, mean normal ≈ +Z (square-rigged, athwartships).

**Incompatibilities (not forced):**
1. Asset has **10 sails on 4 masts/spars** (fore 3, main 3, mizzen 3, sprit 1), not 8 sails / 5 groups (3 masts × 2 + forward + aft). No aft/gaff sail exists (`pavilion_mast` at z ≈ −20 is a flag mast).
2. All sails are **square-rigged**; no yard, boom or gaff bones. Only `attach` / `susp` rope-anchor bones exist; yard pivots must be created.
3. Deployed meshes are skinned to per-sail chains (`.L`/`.R`), some with rope/pulley weights (fore_topsail_down), so rotating a sail means rotating a derived pivot plus its mesh.
4. Mesh names inconsistent/mislabeled (`main_down` = main topsail; `_down_001` is a rope).
5. Areas small vs. wind-model scaling; calibrate via `ShipPhysicsConfig`.
Grouping into 8/5 requires a user decision (e.g. merge topgallant+topsail per mast, drop or define an aft sail).

### 9.1 Sail rig foundation (Phase 4.03B)
- Derived data only: `ship/sailing/*.gd`, `assets/pirate_ship/sailing/pinnace_sail_rig.tres`, `ShipBody/SailPivots` node (empty `Pivot_<id>` Node3Ds). Original FBX, collision, buoyancy, camera untouched.
- Each `SailDef`: deployed/furled mesh, rigging meshes, `sail_bones` (carry only this sail), `shared_bones` (ropes/pulleys), pivot on the mast axis (x = 0, z = group mast z, y = furled-yard centre), area, size, centre of effort, normal.
- **Fore topsail resolved: 43.4 m²** (44.8 raw; the earlier large bounding box came from pulley-weighted vertices). Total deployed area **329.5 m²**.
- Mast z: sprit 16.32, fore 7.43, main −3.51, mizzen −13.40 (pivots snapped ≤ 0.25 m).
- Mapping: 10 deployed + 10 furled meshes, 13 rigging meshes. `fore_topgallant_down_001` is a main-mast rope, attached to `main_topsail`. Main topgallant and mizzen course/topgallant have no rigging meshes.
- **Single-transform rule:** rotate a sail by applying `SailDef.trim_transform(angle)` (ShipBody space, converted to skeleton space) to every bone in `sail_bones` as an absolute global pose, never moving the MeshInstance3D or its pivot node. Verified: 20° trim reproduces the analytic rotation of sail-only vertices to < 1e-5 m and keeps the pivot fixed.
- **Remaining limits:** vertices weighted to shared bones stay in place (up to 3.7 m on fore topsail, 1.7 m main course, 1.2 m fore topgallant; contamination 26–57% on those three) and need rope/pulley retargeting or weight handling in the animation step. Rigging meshes bound to a sail's root bone rotate with it.

### 9.2 Ship scene inheritance (Phase 4.03C)
- `ship/BaseShip.tscn` (root `ShipBody`, script `BaseShip` = `ship_buoyancy.gd` + `physics_config` and `sail_rig` exports) holds shared systems: damping setup, empty `HullCollision`, `SailPivots` (reads the rig from the root), `ChaseCamera`. It contains no asset data.
- `ship/PinnaceTemplate.tscn` inherits it and adds the FBX instance, hull collision shape, mass/centre of mass, 12 buoyancy markers, water mask, `pinnace_sail_rig.tres` and `pinnace_tier3.tres`. `main.tscn` instances it as `ShipBody`.
- Each production tier ship must inherit `BaseShip.tscn` directly (never another tier). Rope retargeting is deferred to the animation phase.

### 9.3 Sail configurations (Phase 4.04)
- Shared data classes: `SailConfig` (key, ideal bearing, peak thrust, per-sail `deployed` and `angles_deg`) and `SailConfigSet` (keys 1–6, `default_key` = 4, `validate(rig)`). Pinnace values live in `assets/pirate_ship/sailing/pinnace_sail_configs.tres`, referenced by `BaseShip.sail_configs`.
- Angle convention: `SailDef.trim_transform`; positive = starboard bearing. Keys 2/3 and 5/6 are exact mirrors. Pinnace (square-rigged) angles: key 1 0°, 2/3 ±60°, 5/6 ±35°, key 4 all furled. Placeholders pending force-model calibration.
- `SailSelector` (created by `BaseShip` when configs exist) maps physical keys 1–6 to `requested_key` and emits `configuration_requested`. No animation, lock or forces yet.

### 9.4 Sail transition controller (Phase 4.05A)
- `SailController` (shared, created by `BaseShip` from `sail_rig` + `sail_configs`; duration = `physics_config.effective_transition_time()`, 3 s) eases per-sail `angles` (rad) and `deployment` (0–1) with smoothstep. Starts at configuration 4.
- Selection is locked during a transition; repeats of the current target are ignored; key 4 interrupts any opening/trimming and closes from the instantaneous state. `SailSelector` only maps keys to `request()`.
- Mesh animation and rope retargeting: Phase 4.05B.

### 9.5 Sail animation and rope retargeting (Phase 4.05B)
- `SailAnimator` (shared, asset-independent) reads `SailController.angles/deployment` and drives `SailDef.pose_transform(angle, furl_scale)` (furl scale about `furl_point`, then trim about the pivot).
- Each moving bone (sail bones + `attachment_bones` within 0.3 m of sail geometry) gets one pure-TRS global override; per-instance skin copies absorb the imported base pose, so no double skeletal transform. Fixed rope anchors are untouched; ropes stretch between fixed and moving ends. This removes the 3.7 m fore-topsail deviation.
- Deployed mesh shows at deployment > 0.001, furled mesh otherwise. `furl_point` (furled bundle centroid) limits the swap offset to ≤ 0.52 m (was 1.83 m).
- Validated (6 configs + partial): vertex error 0.56 mm, fixed drift 0, attachment error 2e-6 m, pivot drift 0, idempotent.
- Known limitation: residual ≤ 0.52 m swap at deployment 0.001.

### 9.6 Sail efficiency (Phase 4.06B)
- `SailEfficiency` (shared, created by `BaseShip` as `sail_efficiency`; no forces applied). `evaluate(wind_xz, ship_transform, controller.angles, controller.deployment)` takes true local wind (`WeatherManager.get_wind_velocity`) and returns per-sail `efficiency`, `propulsion` (>= 0), signed `forward`/`lateral` (ShipAxes FORWARD / STARBOARD) and `pressure` = max(|wind|, min_breeze)² for 4.07.
- Bearing = where the wind comes from relative to the bow (0 ahead, + starboard). Per-sail ideal bearing and peak are interpolated from the `SailConfigSet` over the sail's instantaneous yard angle, so transitions blend smoothly; deployment scales linearly.
- Curve: cos² window around the ideal (half-width 45° forward keys, 60° aft keys; blended). Propulsion = efficiency × forward gate (sin 2β forward of 90°, 0 at 0° and ±90°, 1 from 120°). Off-ideal deployed sails get a signed wind-push (`wrong_set_drag_coefficient`) giving reverse thrust and lateral force; lateral also scales with `lateral_force_coefficient`.
- Peaks: keys 1/5/6 = 1.0, keys 2/3 = 0.65. Coefficients live in `ShipPhysicsConfig` ("Sail efficiency").
- Validated: peaks at 180/±45/±135, mirrored keys 2↔3 and 5↔6 identical (error 1e-14), zero propulsion at 0°/±90°, continuous 4→5 transition.

### 9.7 Aerodynamic sail forces (Phase 4.07)
- `BaseShip._integrate_forces` (after buoyancy/drag) applies, per sail, `F = ½ ρ S |wind|² · Cf · (forward·FORWARD + lateral·STARBOARD)` at the sail's trimmed centre of effort via `state.apply_force`. `S` is the measured `SailDef.area`; `Cf = thrust_coefficient × thrust_scale()`; `ρ = air_density` (all in `ShipPhysicsConfig`). Wind: `WeatherManager.get_wind_velocity` at the ship, floored at `min_breeze`. No velocity/rotation overrides; heel emerges from force height vs. buoyancy.
- 20 s Normal-wind test: key 1 with wind astern 20.2 kN forward (peak 21.3 kN), 0.36 m/s after 10 s; headwind with key 1 −6.4 kN reverse, ship stopped. Heel max ≈ 6.7° (mostly wave motion). No errors.

### 9.8 Hydrodynamic hull resistance (Phase 4.08)
- `ShipBuoyancy._horizontal_hull_drag` (virtual) replaces the isotropic horizontal term per hull sample; `BaseShip` overrides it with ship-local longitudinal/lateral drag, `F = -(k1·horizontal_drag_per_area + k2·|v|)·v · wetted_area`, on water-relative velocity projected on horizontal ShipAxes. Vertical drag and buoyancy are unchanged; the old horizontal term is no longer applied, so nothing is counted twice.
- `ShipPhysicsConfig`: `longitudinal_drag` 0.1, `lateral_drag` 12 (≫ longitudinal), `longitudinal_quadratic` 4, `lateral_quadratic` 40, explicit yaw `yaw_linear`/`yaw_quadratic` × `yaw_drag`. No speed caps or velocity overrides.
- 20 s test (key 1 astern wind, sails closed at 10 s): 0.47 m/s at 10 s (a ≈ 0.047 m/s²), ≈0.47–0.51 m/s after closure; hull drag fwd ≈ 1.4–2 kN; no errors.

### 9.9 Rudder controller (4.09)

- `RudderController` (BaseShip child): A = port, D = starboard, positive angle = starboard. Held input accelerates angular rate (`rudder_acceleration_deg`) up to `rudder_max_rate_deg`; angle clamps at ±`rudder_max_angle_deg` (35°). Release zeroes the rate and retains the angle; no centering or reset.
- `RudderRig` (asset resource, `pinnace_rudder_rig.tres`): skeleton path, `def_rudder` bone, hinge axis (ship +Y). `RudderAnimator` sets one global pose override `R * imported pose` about the bone origin (no double transform; skins untouched).
- `NavigationHUD` shows `RUDDER ±deg`. No hydrodynamic rudder forces yet.

### 9.10 Rudder forces (4.10)

- `BaseShip._apply_rudder_forces`: flat-plate blade at the measured `def_rudder` position (`RudderAnimator.pivot_ship`; blade extent `RudderRig.blade_top_y/bottom_y`). Submerged fraction comes from FFT water height (`WaterHeight`), area = `rudder_area * fraction`.
- Water-relative flow = current − point velocity (includes yaw rate). Blade normal `n = S·cos d + F·sin d` (d>0 trailing edge starboard); force = `rudder_normal_coefficient·q·(w·n)|w·n|·n + rudder_drag·q·|w|·w`, `q = ½ρ_water·A`. Applied via `apply_force`; zero flow gives zero force, reverse flow handled by sign. D pushes the stern to port, turning the bow to starboard.
- Config: `rudder_normal_coefficient`, `water_density`, `rudder_drag`, `rudder_area`.

### 9.11 Preliminary calibration (4.10A)

Pinnace-only overrides in `pinnace_tier3.tres`: `thrust_coefficient` 3.5, `longitudinal_quadratic` 8, `lateral_drag` 2, `lateral_quadratic` 10, `yaw_linear` 5e5, `rudder_area` 14, `rudder_normal_coefficient` 6, `rudder_drag` 0.2. Weak steering was caused by tiny rudder torque against the auto-computed yaw inertia (~1.5e8 kg·m²) and large keel lateral damping. Result (Normal wind, south, key 1): 2.2 m/s at 15 s, ~1°/s turn at full rudder.

### 9.12 Passive wind alignment (4.11)

`BaseShip._apply_wind_alignment`: torque = `weathervane_torque · ½ρ_air·v² · weathervane_area · weathervane_arm · sin(err)` turns the bow downwind (stern to the incoming local wind), plus `weathervane_damping` yaw damping; applied via `apply_torque` only. A speed latch (`weathervane_speed_on` 0.6 / `_off` 1.2 m/s) and a `weathervane_blend_time` ramp make activation smooth; it is off during normal sailing, independent of sail key and rudder angle. Test (stationary, east wind, 30 s): heading 0° → 342° toward west, no oscillation.

### 9.13 Heel and capsize protection (4.12)

`BaseShip._apply_capsize`: natural buoyancy heel is untouched. Unprotected = `can_capsize()` (tier ≤ `capsize_max_tier` 3, policy not NEVER) AND local wind ≥ `capsize_wind_speed` AND incorrect sailing (reverse or lateral > `capsize_lateral_ratio`·forward sail force). Otherwise a smooth corrective torque (`righting_stiffness`, fading in from `righting_onset_deg` to the critical heel, with roll damping), ramped over `protection_blend_time`; no rotation clamps. Unprotected ships lose stability beyond `capsize_vanishing_deg` (`capsize_instability` torque). `capsized` latches at `capsize_irreversible_heel_deg` (hook for sinking); `capsize_critical` flags the critical heel; emergency closing before then restores protection. Diagnostics: `tilt_deg`, `heel_deg`, `capsize_protected`.

### 9.14 Maneuver momentum calibration (Phase 4.11A)

- Root cause of weak turning: the scene's rigid-body `angular_damp` (0.5 1/s) dominated yaw resistance (~2e6 N·m at 1.5°/s). `ShipPhysicsConfig.angular_damp_override` (negative = keep scene value) now replaces it per asset; pinnace uses 0.08.
- Pinnace overrides (`pinnace_tier3.tres`): `rudder_normal_coefficient` 40, `lateral_drag` 3, `lateral_quadratic` 15, `longitudinal_quadratic` 5, `yaw_linear`/`yaw_quadratic` 2e5.
- Wind alignment is also gated by forward sail thrust (`weathervane_thrust_threshold` 5 kN): a viable sail configuration keeps the weathervane latch off.
- `last_sail_yaw_torque` and `last_rudder_yaw_torque` are exposed for diagnostics.
- Test (South wind, key 1 to 45 s, full port rudder, keys 6 then 3 at heading <= 292°): peak 4.8°/s at ~4 m/s, minimum speed 1.32 m/s in the 255–285° sector, heading 232° reached at 71 s after the turn start, weathervane weight 0.

### 9.15 Capsize recovery and debug sail guidance (Phase 4.12A)

- Damping: rigid-body `angular_damp` is 0; `_apply_yaw_drag` applies inertia-scaled `yaw_damp` (vertical) and `roll_pitch_damp` (horizontal) torques. Pinnace: yaw 0.08 (4.11A behaviour kept; peak 4.86°/s re-measured), roll/pitch 0.5.
- Stability loss replaces the tipping torque: unprotected, a torque opposing the righting direction, `stability_loss_stiffness · sin(tilt) · smoothstep(onset, vanishing, tilt)` (1.2e7), cancels/reverses the righting lever smoothly. No clamps.
- Emergency closure (key 4 requested) ends vulnerability immediately; protection blends in over 1.5 s while the sails ease off.
- `SailEfficiency.drive_of / config_drive / best_config / next_viable` feed `NavigationHUD.guidance_text()` (debug builds only; never switches sails). Dead zone: best drive < `guidance_min_drive` (0.2) → "COAST — NO FORWARD THRUST" plus next viable key and turn degrees in the rudder/yaw direction.
- Storm tests: Tier 3 closure at 35° peaked 43° and recovered to 3°; without closure it capsized; fresh Tier 4 peaked 21.7°, protected.

### 9.16 Anchor system (Phase 4.13)
`AnchorController` (shared, in BaseShip): X toggles. Deploy needs fully closed sails (key 4, deployment 0); states RELEASING 3 s → DESCENDING 3 s → HOLDING → RETRIEVING 10 s. Sail opening is refused (`SailController.external_lock`) until fully retrieved; key 4 stays allowed. The anchor is a fixed world point under the hawse; when horizontal hawse distance exceeds `anchor_chain_length`, a spring-damper chain force (capped by `anchor_max_tension`, weighted by a smooth hold ramp) is applied at the hawse via `apply_force`. No position/velocity overrides. All values in `ShipPhysicsConfig` (Anchor group).
