# Phase 3 validation · 2026-11-30

The shared clock and near-ship analytical parity meet their targets. The controlled heave response is outside the 0.8–1.2 diagnostic band. The rendered far-field mesh can differ from the physical surface by metres. All durations below are simulation seconds at 60 physics ticks/s in Godot 4.7.2 with Jolt. GPU runs used Forward+ on an NVIDIA RTX 3070 Laptop GPU.

## Clock and files

1. `ocean/ocean_clipmap.gd` owns `OceanClipmap.ocean_time`, initially 0 seconds. `physics_time(delta)` advances it only on the first unpaused call in an engine physics frame, records `_clock_frame`, uploads the `ocean_time` shader uniform and returns the same value. The ocean's own physics callback also calls this method so time advances even without a ship.
2. `ship/ship_buoyancy.gd` calls `ocean.physics_time(state.step)` once at entry to `_integrate_forces`, before the marker loop. All 12 queries use the returned local `time`. In a trace of 600 active ticks the body callback advanced the clock first 600 times, with zero material-uniform mismatches. Subsequent callers reuse the frame's value.
3. `ocean/ocean_debug_query_sphere.gd` reads `ocean.ocean_time` in its display update. `ocean/shaders/gerstner_ocean.gdshader` reads the uniform for displacement and ripple phase. The near-field LOD passband previously rejected all eight waves. Correcting the mask restores their existing displacement formula.
4. `ocean/ocean_height.gd` stops the horizontal inverse when successive source positions differ by at most 10 µm, with an 18-step limit. The former five-step inverse reached 39.703 mm of analytical error at maximum settings.
5. At time scales 1, 0.5 and 2, 120 ticks advanced the clock by 2, 1 and 4 s respectively. Over 120 paused frames it advanced 0 s. Over 120 frames after resume at scale 1 it advanced 2 s (measured at a consistent end-of-physics boundary).

## Actual GPU readback

Each probe sampled 0–60 s inclusive, 3,601 time snapshots at each of four world positions. Four top-down orthographic viewports read the centre pixel of the production clipmap triangles. A diagnostic material retained the production vertex displacement and exported its displaced Y as a varying. Its replacement fragment stage evaluated the same shader kernel with a 28-step horizontal inverse at the target. Three floating-point channels encoded absolute analytical GPU vs production CPU, interpolated triangle vs analytical GPU, and triangle vs CPU error. The readback included a known RGB calibration. The CPU query used the same tick snapshot. Readback used Godot's RGBA half-float viewport texture.

Normal sea, **millimetres, RMS / maximum**. The first three columns test the fine grid centred at each probe, as when the ship travels there. The final column tests the same points with the grid held at the origin, including actual LOD filtering and triangle interpolation.

| XZ (m) | Analytical GPU–CPU | Fine mesh interpolation | Fine mesh–CPU | Fixed grid mesh–CPU |
|---|---:|---:|---:|---:|
| (0, 0) | 0.068 / 0.392 | 2.374 / 8.621 | 2.378 / 8.636 | 2.378 / 8.636 |
| (100, 100) | 0.068 / 0.372 | 2.379 / 7.565 | 2.386 / 7.565 | 22.523 / 94.238 |
| (800, 800) | 0.065 / 0.395 | 2.318 / 7.122 | 2.320 / 7.210 | 2744.920 / 6640.625 |
| (−800, −800) | 0.079 / 0.459 | 2.442 / 8.408 | 2.444 / 8.469 | 2762.582 / 6792.969 |

At maximum wind and steepness, analytical RMS / maximum (mm) in the same order was 0.130 / 0.737, 0.132 / 0.868, 0.132 / 0.666 and 0.135 / 0.698. Largest fine-mesh interpolation error was 9.216 mm and largest fine-mesh vs CPU error was 9.087 mm. Distant LOD geometry is a visual approximation; ship-local results apply when the grid follows the ship.

## Physical scale and calm equilibrium

| Quantity | Measurement |
|---|---|
| Convex collision hull, length × beam × height | 12.000 × 2.500 × 1.300 m, local extents from (−1.25, −0.85, −8) to (1.25, 0.45, 4) |
| Imported visual hull submesh, transformed bounds | 7.300 × 1.994 × 2.274 m (hull alone, excluding rig and other meshes) |
| Mass / effective gravity | 2,500 kg / 9.8 m/s² |
| Local centre of mass from the physics engine | (0.000, −0.200, −1.469) m |
| Calm equilibrium at 30 s | Waterline to lowest collision keel 1.29255 m, lift 24,500.007 N vs weight 24,500 N, speed 0.0000055 m/s |
| Spring stiffness | 5,000 N/m for each submerged point |
| Point damping / water resistance | 520 N·s/m × clamped immersion fraction × negative point velocity, all three axes |
| Linear / angular body damping | Body settings 0.35 / 1.1 s⁻¹, effective engine totals 0.45 / 1.20 s⁻¹ |
| Longitudinal / lateral resistance | Same linear point drag in both directions. No separate surge or sway coefficient. |
| Depth and force bounds | Depth clamped to [0, 1.4] m. Effective maximum spring lift 7,000 N. A secondary lift ceiling is 10,300.5 N. Velocity damping is added after the lift clamp, so total force magnitude can exceed 7,000 N. |

Marker positions in hull-local metres. The six rows specify all 12 nodes.

| IDs | Odd marker XYZ | Even marker XYZ |
|---|---|---|
| 01 / 02 | (−0.98, 0, −7.6) | (0.98, 0, −7.6) |
| 03 / 04 | (−0.98, 0, −5.2) | (0.98, 0, −5.2) |
| 05 / 06 | (−0.98, 0, −2.8) | (0.98, 0, −2.8) |
| 07 / 08 | (−0.98, 0, −0.4) | (0.98, 0, −0.4) |
| 09 / 10 | (−0.98, 0, 2.0) | (0.98, 0, 2.0) |
| 11 / 12 | (−0.98, 0, 3.8) | (0.98, 0, 3.8) |

## Controlled heave

A 700 N·s vertical impulse at calm equilibrium produced seven positive heave peaks over six cycles, from 20.300 to 28.033 s. Measured damped free-heave period **1.289 s**. The 120 m forcing wavelength is 10× the collision hull length. One active wave, effective amplitude 0.250 m, wind strength 0, seven amplitudes zero. With zero wind, the existing amplitude multiplier is 0.72, so the temporary first-slot input was 0.25/0.72 m.

The existing phase equation uses angular frequency `0.32 * sqrt(g/k)` at zero wind. The wave period was **1.43448 s**. For wavelengths of 120 m or more this formula cannot reach the requested minimum of 3.867 s. The run is near the heave resonance and cannot establish the slow-wave limit.

After three periods, measured ten complete periods (4.30344–18.64825 s). Identical first-harmonic projections of hull-origin Y and queried water height at its moving XZ gave **0.74742 m ship amplitude, 0.24877 m wave amplitude, response 3.00449, lag 114.445° (0.456 s)**. Maximum absolute pitch **1.988°**, roll **6.544°**. Upper depth clamp active in **0.000%** of point-ticks in the measurement window. The measured ratio exceeds the diagnostic target.

## Repeat runs

Maxima include startup. Depth is raw submersion before clamping. Force is the magnitude of the actual vector passed to `apply_force`, including damping. Heave and wave amplitude here are half the peak-to-peak range after 10 s, matching the prior stress protocol. Full per-point maxima for each case are in the measurement bundle.

| Case | Duration | Max depth / force at any point | Max speed / angular speed | Max abs pitch / roll | Heave / wave amplitude | Upper clamp |
|---|---:|---:|---:|---:|---:|---:|
| Calm | 30 s | 0.752 m / 3,835 N | 1.774 m/s / 0.035 rad/s | 0.759° / 0.000° | 0.00071 / 0 m | 0% |
| Normal | 60 s | 6.099 m / 10,097 N | 5.052 m/s / 2.119 rad/s | 11.842° / 31.206° | 1.758 / 4.853 m | 19.407% |
| Maximum wind 1.5, steepness scale 2 | 180 s | 6.708 m / 10,114 N | 4.450 m/s / 1.133 rad/s | 7.837° / 15.126° | 0.895 / 6.011 m | 20.647% |
| Normal at (800, 0, 800) | 60 s | 6.099 m / 10,097 N | 5.051 m/s / 2.119 rad/s | 11.842° / 31.207° | 1.758 / 4.853 m | 19.407% |

Per-marker maxima below are **raw depth (m) / applied force magnitude (N)**. Each column maximum is measured independently.

| Marker | Calm | Normal | Maximum | Far |
|---|---:|---:|---:|---:|
| 01 | 0.631 / 3,208 | 5.730 / 9,785 | 6.624 / 10,114 | 5.730 / 9,786 |
| 02 | 0.631 / 3,208 | 5.785 / 9,683 | 6.708 / 9,714 | 5.785 / 9,681 |
| 03 | 0.656 / 3,333 | 5.625 / 9,481 | 6.510 / 9,783 | 5.624 / 9,482 |
| 04 | 0.656 / 3,333 | 5.034 / 9,312 | 6.527 / 9,602 | 5.033 / 9,313 |
| 05 | 0.681 / 3,463 | 5.811 / 9,572 | 6.105 / 9,453 | 5.811 / 9,563 |
| 06 | 0.681 / 3,463 | 5.309 / 9,448 | 6.060 / 9,497 | 5.309 / 9,448 |
| 07 | 0.706 / 3,595 | 5.926 / 9,814 | 5.769 / 9,172 | 5.926 / 9,814 |
| 08 | 0.706 / 3,595 | 5.600 / 9,386 | 6.123 / 9,393 | 5.600 / 9,386 |
| 09 | 0.732 / 3,731 | 6.099 / 9,818 | 5.895 / 9,084 | 6.099 / 9,818 |
| 10 | 0.732 / 3,731 | 5.503 / 9,721 | 5.877 / 9,288 | 5.503 / 9,721 |
| 11 | 0.752 / 3,835 | 6.059 / 9,820 | 6.045 / 9,205 | 6.059 / 9,820 |
| 12 | 0.752 / 3,835 | 5.361 / 10,097 | 6.056 / 9,210 | 5.361 / 10,097 |

Every recorded state was finite, with zero capsizes and zero launch or sink events lasting at least one second. Subsecond episodes occurred. Testing **all ten collision vertices** against their own local water heights on each tick gave the following contiguous all-above / all-below episode counts and longest durations.

| Case | All above | Longest | All below | Longest |
|---|---:|---:|---:|---:|
| Calm | 0 | 0 s | 2 | 0.500 s |
| Normal | 84 | 0.350 s | 86 | 0.300 s |
| Maximum | 464 | 0.367 s | 414 | 0.150 s |
| Far | 84 | 0.350 s | 86 | 0.300 s |

The earlier one-second dry-marker/centre-deck event thresholds also produced zero events. No collision-volume integration was used; episode boundaries resolve to one physics tick.

The far test translated both spawn and wave phase origin by (800, 800) in the probe only. Each inverse still iterated in world coordinates. Both runs started at rest, water level 0, same orientation and clock. Max paired Y difference **0.496 mm**, RMS **0.104 mm**. Max paired pitch / roll differences **0.0049° / 0.0153°**.

**Folding:** In the full-detail analytical surface the horizontal Jacobian is the identity minus a sum of directional outer products. Each norm is bounded by its clamped steepness divided by the wave count. At maximum settings the sum is 0.71375, giving a smallest eigenvalue of at least 0.28625 and a globally contractive horizontal inverse. The production spectrum cannot fold under these settings. Finite inverse iteration and coarse visual LOD still introduce numerical and representation errors.

## Matched visual captures and evidence

[Before](validation/phase3/before.png) · [Clock only](validation/phase3/clock-only.png) · [Final](validation/phase3/after.png) · [Raw measurements and probe scripts](validation/phase3/measurements.zip)

All three captures use the production scene, original sun, environment, exposure and ship camera, frozen hull pose, 1152 × 648 pixels, after 120 physics frames. The original shader had its own time origin. Mean water RGB in the same clear-water region (x=0…479, y=380…647) went from (3.7, 21.3, 29.6) to (4.7, 20.0, 27.4) on a 0–255 scale. Clock-only appearance was effectively identical to baseline. The final surface has visible broad highlights and swell variation but remains dark under the ship camera. The readback above quantifies the agreement with the physical surface.

The simulation tests ran in separate processes with in-memory presets and clock starting at zero. A fresh production load verified the shared resource identity, all eight original amplitudes, wind 0.82, steepness scale 1 and mass 2,500 kg. Game-side changes are limited to the five files listed under Clock and files. Evidence under `validation/` is excluded from Godot import via `.gdignore`.

## Camera System · 2026-12-01

The gameplay camera is `ShipBody/ChaseCamera` in `res://main.tscn`, driven by `res://ship/chase_camera.gd`. The production ocean used for these tests is `Ocean` (OceanWater, FoamScene.tscn). The earlier ocean and buoyancy sections record the project at their original validation date.

| Accepted step | Behavior |
|---|---|
| 1 | Independent orthographic camera. The initial world offset is (7, 19, 14) m. |
| 2 | Exponential follow with bounded lag. A teleport snaps the tracking anchor on the next camera update. |
| 3 | Water clearance protects the camera origin and all four near-plane corners. |
| 4 | Hold left mouse over gameplay to orbit. Moving right reduces azimuth. Moving upward lowers elevation, as approved. Releasing or losing window focus ends the drag. |
| 5 | Wheel up zooms in. Wheel down zooms out. Zoom changes exponentially. |
| 6 | Requested orbit radius scales with displayed orthographic size. Ship geometry can push the eye outward. |
| 7 | Selected angles and target zoom survive tracking, teleport and safety corrections. |
| 8 | V smoothly restores defaults using the shortest azimuth path. Valid orbit movement or wheel input takes over from the displayed view. Key repeat is ignored. Focused text fields and GUI-consumed input retain their controls. |

**Configuration**

| Export | Default | Unit |
|---|---:|---|
| camera_offset | (7, 19, 14) | m in world axes |
| follow_half_life | 0.06 | s |
| max_follow_lag | 0.30 | m |
| teleport_threshold | 10 | m between target samples |
| water_clearance / ship_clearance | 0.75 / 0.50 | m |
| reset_half_life / zoom_half_life | 0.10 / 0.08 | s |
| horizontal_sensitivity_deg / vertical_sensitivity_deg | 0.20 / 0.20 | degrees per pixel |
| min_elevation_deg / max_elevation_deg | 25 / 80 | degrees above horizontal |
| default_zoom_size / min_zoom_size / max_zoom_size | 15.5 / 9.3 / 31 | m of orthographic span |
| zoom_step_multiplier | 1.12 | factor per wheel press |

The render update uses the ship's interpolated transform when available. It smooths the anchor, computes the requested eye using the displayed zoom, and aims at the actual target. The requested radius is the offset length multiplied by displayed size divided by default size. The ship's transformed bounding box is projected along the target-to-eye direction. The eye must clear the furthest projection by the near distance plus ship clearance. The water check then extends the same ray until both the origin and the lowest near-plane corner clear the water bound. OceanWater bounds the surface by sea level plus the sum of absolute amplitudes plus 0.05 m. A corrected pose includes a 0.00025 m rounding margin.

The camera caches the 54 populated mesh instances and convex hull at startup. Per-bone bounds enclose skinned influences. Skeleton updates invalidate and refresh the pose bounds before rendering. Whole-ship transforms apply to the cached local box, including scale. Replacing meshes or collision shapes, adding geometry, or moving descendants independently requires rebuilding the cache. The current import has three empty mesh nodes.

After scale correction, recalibrate the offset and three orthographic sizes against the visible hull and masthead. Review follow lag, teleport threshold and both clearances in world metres. Recheck near/far clipping and portrait framing. Angular sensitivities, angle limits, timing and the wheel multiplier are independent of model units.

**Integration measurements**

Rendered tests used Godot 4.7.2 Forward+ with the production scene. Normal wave amplitudes were 1.3, 1.1, 0.5 and 0.3 m, wavelengths 120, 80, 26.57 and 13 m, directions 0°, −10°, 15° and −45°, speeds 5, 8, 3 and 5, and steepnesses 0.8, 0.6, 0.8 and 0.2. WaveData has no configured maximum. The 60-second stress condition used those same waves at full amplitude, setting amplitude_effect to 0 in memory (production 0.4). It recorded 3.89147 m minimum ship-box clearance, 0.750198 m minimum water clearance, and zero violations.

All five requested render sizes passed aiming, orbit, wheel, reset and water checks. Independently projecting every visible posed mesh vertex at the initial default view confirmed the whole ship fit at 1280×720, 1920×1080, 2560×1440, 1024×768 and 720×1280. The larger and portrait targets used a correctly sized rendered viewport in a smaller desktop window. Close zoom crops the sails at the image edge. Screenshots in `validation/camera/` are default.png, minimum-zoom.png, maximum-zoom.png, minimum-elevation.png, maximum-elevation.png and v-reset.png.

An isolated 1 m request high above the ocean produced effective distances of 5.70311, 10.85596 and 21.16166 m at uniform scales 0.5, 1 and 2. Minimum near-plane gaps to the transformed ship box were 0.500272, 0.500266 and 0.500255 m respectively. Input regression checks exercised manual reset cancellation, approved vertical direction, focused text input, UI scroll isolation and teleport recovery.

Two ocean texture references in water_ext/scenes/FoamScene.tscn have stale UIDs. The sky EXR and sea foam PNG load through their valid paths. The F3 handler remains in ui/ocean_debug_panel.gd, but the production scene does not instantiate it. Verbose reproduction of the historical shutdown warning found an unattached test monitor Node retaining its script. Freeing that monitor in the same temporary harness removed the leak warning. These three issues were independent of gameplay camera code.

**Step 9 functional status — PASS.** A fully sampled 180-second normal run and a 60-second full-amplitude run recorded zero near-plane intersections, camera origins inside the ship bounds, or water violations. The minimum ship-box and near-plane water gaps across these runs were 3.89147 m and 0.75019 m. The camera origin stayed at least 6.29 m above the water bound across the stress runs, including the focus repeat. Maximum aiming error was 0.000029°. Uncommanded stored-angle and target-zoom drift were zero. One gameplay camera was active in the root viewport. Foam/depth subviewport cameras are separate. No parser or runtime errors occurred in gameplay.

The normal run completed 22 full zoom cycles and 22 smooth resets (maximum 1.33334 s), with elevation sweeps, simultaneous orbit and zoom, re-grabs and both kinds of reset interruption. A repeat added a 720° orbit sequence and actual desktop focus loss/recovery. Dragging ended on focus loss and resumed on re-grab. That repeat sampled 180 seconds and the simulation also advanced 2.25 s while the harness waited for window events. An isolated orientation/teleport run verified zero teleport lag and zero residual displacement after both forced safety corrections. A separate 300-frame late-pose test produced 300 rebuilds, zero stale frames, and zero independently measured posed meshes outside the bounds. Minimum forced ship clearance was 0.50024 m. Across the additional safety fixtures minimum water clearance was 0.75016 m and maximum aiming error was below 0.000136°.

**1080p performance.** A separate 60-second wall-clock run rendered the production scene fullscreen. Texture readback verified 1920×1080. Godot 4.7.2 Forward+ / Vulkan, Intel Core i7-11800H, NVIDIA GeForce RTX 3070 Laptop GPU, VSync off, unlimited FPS. After warm-up, 17,679 rendered frames averaged 294.65 FPS. The reciprocal of the mean slowest 1% frame time was 123.76 FPS. Frame times were 6.548 ms at P95 and 7.071 ms at P99. Five frames exceeded 16.667 ms, worst 20.324 ms. Timing around the production camera process averaged 34.42 µs and peaked at 156 µs, with zero steady-state bounds rebuilds. These results exceed 60 FPS on average and at the 1% low, with occasional individual frame-budget misses. The camera cost is too small to explain those misses on its own. Other subsystems were not individually profiled.

## Tier 3 Ship Scale and Physics

**Step 8 integrated validation, 2026-12-01 — PASS.** Measured on the production scene with Godot 4.7.2 and Jolt. Test instrumentation and temporary conditions existed only in separate engine processes. The captures and physics measurements below concern the current four-wave ocean.

### Geometry and rigid body

The posed visible vertices of `assets/pirate_ship/model/ship_pinnace_1k.fbx` were measured in ShipBody-local meters. Both scales are (1, 1, 1). The model offset is (0, 0.2, −2), forward +Z, up +Y. The hull spans 33.18369 m length, 9.065817 m beam and 10.33729 m height. Complete visible geometry spans 39.78896 × 9.606006 × 32.57508 m. Differences from the design references are within 0.00002 m.

Mass is 389330 kg. Custom COM is (0.013, 1.61368, −1.936) m. An isolated Jolt body using the production shape and mass properties returned automatic principal inertias of 30,199,506, 28,459,786 and 4,514,808 kg·m². These represent convex-collider mass distribution. The scene has one 64-point convex shape, `assets/pirate_ship/hull_collision.tres`, layer/mask 1/1. The ocean subtree contains zero collision objects.

### Buoyancy configuration

Design local waterline is +1.0 m, keel −2.199325 m and target draft 3.19932 m. Each marker is a direct ShipBody child. Its offset puts its sampling point on the design waterplane. Positions and offsets are local meters.

| BuoyPoint | XYZ | Reference volume (m³) | Waterplane area (m²) | Sampling offset XYZ |
|---|---|---:|---:|---|
| 01 | -2.2988477, 1.6352792, -15.354473 | 10.911436 | 7.753749 | 1.1880298, -0.6352792, 0.5911713 |
| 02 | 2.3244185, 1.6352785, -15.354473 | 10.912380 | 7.753749 | -1.1880298, -0.6352785, 0.5911713 |
| 03 | -2.8477726, 0.02481182, -10.045082 | 33.431997 | 18.619199 | 0.8044559, 0.9751882, -0.023099024 |
| 04 | 2.8733494, 0.024809405, -10.045082 | 33.437288 | 18.619199 | -0.8044559, 0.9751906, -0.023099024 |
| 05 | -3.2714982, -0.71019155, -4.735692 | 47.094927 | 22.592121 | 0.8189045, 1.7101916, -0.014145885 |
| 06 | 3.2970834, -0.7101911, -4.735692 | 47.103867 | 22.592121 | -0.81890523, 1.7101911, -0.014145885 |
| 07 | -3.3857098, -0.80999607, 0.57369876 | 49.741715 | 23.762524 | 0.8077203, 1.8099961, 0.052575946 |
| 08 | 3.4113011, -0.8099961, 0.57369876 | 49.751641 | 23.762524 | -0.8077196, 1.8099961, 0.052575946 |
| 09 | -3.1411057, -0.37419382, 5.8830895 | 40.524789 | 21.387878 | 0.8040941, 1.3741938, 0.0695395 |
| 10 | 3.166703, -0.37419343, 5.8830895 | 40.532125 | 21.387878 | -0.80409354, 1.3741934, 0.0695395 |
| 11 | -1.7609656, 2.6555393, 11.19248 | 8.195533 | 6.359529 | 0.323394, -1.6555393, -1.2667843 |
| 12 | 1.786566, 2.6555374, 11.19248 | 8.196449 | 6.359529 | -0.32339272, -1.6555374, -1.2667843 |

The 12 patches independently clamp displaced volume between zero and 2.5 times reference volume. Effective stiffness is 1025 × 9.81 × patch area N/m. Reference buoyancy height is −0.108 m. Vertical/horizontal drag coefficients are 3500/155 N·s/m³, wetted-area weighting caps at 1.5, and drag magnitude caps at instantaneous patch lift. Body angular damping is 0.5 s⁻¹ in replace mode. Godot gravity is 9.8 m/s². The hydrostatic force law uses 9.81.

### Flotation and contact tests

- **Calm water, 120 s.** Last 30 s mean local waterline 0.997986 m, estimated draft 3.197306 m, roll −0.000077°, pitch −0.001383°. Mean lift 3,815,356.5 N vs runtime weight 3,815,434 N (−0.00203%). No measurable settled position drift, growing oscillation or non-finite state.
- **Production waves, 300 s rendered at a fixed 60 simulation ticks/s.** Draft was measured below the analytical water surface at the instantaneous lowest posed keel vertex. Range 1.307808–4.985058 m. Heave about the mean-water design position −1.962036 to +1.841274 m, roll −8.99788° to +9.54758°, pitch −8.28207° to +9.04467°. Horizontal displacement from spawn peaked at 0.786 m and ended at 0.537 m. Peak summed hydrostatic lift was 5,166,449 N, peak patch lift 774,739 N and peak patch force including drag 765,267 N. Upper saturation 0/216,000 patch-ticks. All states finite. Heave standard deviations over five successive minutes were 0.902, 0.901, 0.891, 0.980 and 0.850 m. No sustained flotation loss or growing response.
- **Visual surface.** Frames at 3, 150 and 299.83 s showed a continuous hull-water contact at gameplay scale. This is sampled visual evidence. The CPU surface omits approximately 0.025 m of shader detail and render mesh interpolation can introduce local differences. The ship model uses linearized displacement patches about design trim and capped drag.
- **Contacts.** Isolated 0.10 m-radius sphere sweeps compared the production convex collider with the baked triangle surface of the actual visual hull. At bow (+Z, X=0.013, Y=1), contact was 0.534 m early. At stern (−Z, X=0.013, Y=3), 0.591 m early. At broadside (−X, Y=1, Z=0), 0.009 m late. These are local contact offsets, not worst-case bounds for all approaches.

### Camera and performance

The orthographic scene override uses offset (31.818182, 86.36364, 63.636364) m, default requested radius 111.8958 m, sizes 42.272727 / 70.454545 / 140.909091, and elevation 25–80°. At 1280×720 the minimum default framing margin was 79.77 px. Orbit, upward drag decreasing elevation, release/persistence, both zoom limits, V reset, both reset interruptions, focused UI isolation and active root camera checks passed. Maximum follow lag was 0.199 m and aiming error 0.000010°. Minimum conservative ship/water gaps in the endurance run were 16.019/26.621 m with zero violations. Separate forced teleport, skeleton and water correction tests reached 0.500252/0.750183 m while retaining safety. Teleport recovery restored 111.8958 m.

In a separate 60 s fullscreen 1920×1080 run, Vulkan Forward+ on Intel i7-11800H and NVIDIA RTX 3070 Laptop GPU averaged 234.94 FPS. VSync disabled, FPS uncapped. The reciprocal mean duration of the slowest 1% was 65.71 FPS. P95/P99 post-draw intervals were 8.379/11.069 ms. Mean/peak CPU callback costs were 1.411/3.022 ms per buoyancy tick and 0.041/0.340 ms per camera update. Physics averaged 60.014 Hz. Two FoamScene texture UID warnings fell back to valid file paths. No gameplay parser or runtime errors.

### Future ship assets and evidence

Mass, COM, convex shape, patch number/layout/weights and camera overrides are scene data. Future ships need local-meter hull geometry, their own collider, calibrated mass/COM and hydrostatic patch metadata, a valid ocean path and independent framing measurements. Place weighted markers directly under the body because the force law uses marker-local positions. The shared solver collects all descendant Marker3D nodes, so unrelated markers can invoke legacy spring forces. Camera tracking assumes its parent is the target body. Shared water physics assumes vertical buoyancy and one ocean settings resource. Five ship assets with five levels per tier can supply independent configurations. Progression remains outside this validation.

Raw measurements are under `validation/ship_scale/integrated/`. In the waves CSV, time is seconds, length is meters, angles are degrees, force is newtons, saturation is cumulative and drift is horizontal displacement from spawn. In the calm CSV, draft is the projected keel-depth estimate at the ship origin, and torque is in N·m.

## Ocean Step 12 · Final validation · 2026-12-01

### Completed ocean systems
- 3-cascade FFT ocean (256/64/16 m, 256² each; two physical, one visual-only ≤0.025 m), production default; Gerstner kept as fallback.
- Async GPU displacement readback (~30 Hz) shared by all CPU height queries (`WaterHeight`), with stale-snapshot handling.
- Appearance (absorption, Fresnel, specular), FFT Jacobian foam, GPU sea spray (512 max), hull masks.
- `WeatherManager`: five presets, 120 s transitions, procedural wind, direction rate limits, gusts, seeded Markov weather cycle (off by default), regional wind field `get_wind_velocity(xz)`.
- Per-cascade wave response lag (180/60/15 s) driven by sustained wind; weather-driven foam, spray, fog, sky, sun and rain (2048 max).
- `OceanCurrentManager` (default 0 m/s) integrated into buoyancy drag; ship wake (`ShipWake` + `WakeField`, 192 pooled points).

### Final profile (1080p, uncapped, VSync off, 15 s each)
| Preset | Avg FPS | 1% low | Physics ms/frame | 12 height queries | Snapshot fresh | Errors |
|---|---|---|---|---|---|---|
| Normal (Hs 2) | 256 | 166 | 1.61 | 0.36 ms | 100 % | none |
| Storm (Hs 5) | 240 | 140 | 1.60 | 0.38 ms | 100 % | none |
Only warnings: two pre-existing invalid UIDs in `FoamScene.tscn`. No critical issue; nothing optimized.

### Cleanup audit
- RenderingDevice RIDs freed on `NOTIFICATION_PREDELETE` (`render_context.gd`, `wave_generator.gd`); `FFTOcean`/`SeaSpray` freed on mode switch; `clear_fft()` on exit; `ShipWake` unregisters on exit. No leak messages at shutdown.

### Multiplayer readiness (not implemented)
- Ready: deterministic seeded weather, wind, gusts, cycle and currents keyed to `simulation_time`.
- Not ready: `WaterHeight` is static/single-ocean; CPU heights come from local GPU readback (non-deterministic across machines, wall-clock stamps); `ocean_time` is local; wakes use wall-clock time. Needs a shared synchronized clock and server-authoritative buoyancy.

### Pending limitations
- Storm 1% low (140 FPS) is the lowest; the bottleneck is GPU/fragment cost, not CPU.
- Markov cycle tuning: Rough is more common than Light and Storm is rare.
- Wake is CPU-pooled discs (192 points max, per-fragment loop); no wake displacement or spray.
- Regional wind is not yet used by FFT or sails; `WaterHeight` height queries cost ~30 µs each.
