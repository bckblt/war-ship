# Ocean v2 handoff

Run [main.tscn](main.tscn) to start on the schooner. F1–F5 select the five ship tiers and F6 selects the pinnace. [OceanShipPreview.tscn](ocean_v2/OceanShipPreview.tscn) starts on the pinnace and supports the same ship selection on Ocean V2. [OceanV2.tscn](ocean_v2/OceanV2.tscn) shows water alone. Keep future prompts and reports concise and in English. Preserve both oceans, legacy sailing support, calibrated ship physics and original assets.

## Completed milestones

| Step | Implementation | Key files |
| --- | --- | --- |
| O1 | Instance-based, headless-compatible core. SI units, sea level Y = 0, gravity 9.81 m/s², seawater density 1025 kg/m³. The 60 Hz clock starts at zero. | [SeaState](ocean_v2/core/sea_state.gd), [OceanClock](ocean_v2/core/ocean_clock.gd) |
| O2 | JONSWAP spectrum with 32 logarithmic bins spanning 0.5–3 times peak frequency. γ = 3.3, σ = 0.07 below peak and 0.09 above. Seed 42 sets phases and directions within ±35° of downwind. | [WaveSpectrum](ocean_v2/core/wave_spectrum.gd), [WaveSampler](ocean_v2/core/wave_sampler.gd) |
| O3 | A 128 × 128 m center at 0.5 m spacing and six stitched rings snap to the follow target. Ring half-extents double from 128 to 4096 m and spacing from 1 to 32 m. | [Mesh](ocean_v2/render/clipmap_mesh.gd), [clipmap](ocean_v2/render/ocean_clipmap.gd) |
| O4 | CPU and GPU share world XZ, packed coefficients and clock-derived phase offsets. All 32 waves contribute in the center. Distant rendering attenuates undersampled waves. | [Sampler](ocean_v2/core/wave_sampler.gd), [shader](ocean_v2/render/water.gdshader) |
| O5 | Opaque deep-blue water uses Schlick F₀ = 0.0204, metallic 0 and base roughness 0.06. Two micro-normal layers span 0.25–2 m and shape sky reflections and sun highlights. | [Water material](ocean_v2/render/water.gdshader) |
| O6 | Visual crest foam uses signed steepness `Σ 2·k·A·cos(θ)`, thresholds 0.10–0.25 and distance-filtered world-space noise. Warm white, roughness 0.65, maximum opacity 0.85. | [CrestFoam inspector group](ocean_v2/render/water.gdshader) |
| O7 | Manual weather presets support zero wind. True wind turns at ≤0.5°/s, including during a change of target. | [Controller](ocean_v2/core/weather_controller.gd), [weather spectrum](ocean_v2/core/weather_spectrum.gd) |
| O8 | The preview instances the original pinnace. Its optional ocean provider supplies buoyancy height, orbital velocity for drag and the chase camera’s conservative wave bound. | [Template](ship/PinnaceTemplate.tscn), [buoyancy](ship/ship_buoyancy.gd), [camera](ship/chase_camera.gd), [controls](ship/base_ship.gd) |
| O8.1 | Each clipmap tracks up to eight hull masks in its 3D world. The shader uses inverse hull-mask transforms and baked cross-sections to discard water fragments inside moving hulls. | [Pinnace mask](assets/pirate_ship/water_mask.tscn), [clipmap](ocean_v2/render/ocean_clipmap.gd), [shader](ocean_v2/render/water.gdshader) |
| O8.2 | Weather crossfades fixed 32-wave spectra over 120 s. Old and target amplitudes use cos(α) and sin(α), with α = (π/2)·smoothstep(0, 120, elapsed). On interruption, the outgoing blend keeps evolving. CPU and GPU sample every active component at the same clock time. | [Weather spectrum](ocean_v2/core/weather_spectrum.gd), [clipmap](ocean_v2/render/ocean_clipmap.gd), [shader](ocean_v2/render/water.gdshader) |
| O8.3 | Opaque deep-ocean shading uses surface lighting, crest foam and hull cutouts. The shader no longer samples screen color or depth. | [Water material](ocean_v2/render/water.gdshader) |
| O8.4 | Each LOD ring skips waves that have faded across the entire ring. The 128 m center retains every active bin, including during weather fades. Cached uniforms, grid transforms and culling bounds serve the same stitched 8192 × 8192 m clipmap. | [Clipmap](ocean_v2/render/ocean_clipmap.gd), [shader](ocean_v2/render/water.gdshader) |
| S1 | The pinnace starts fully furled. W adds one group per press in order (three topsails, three courses, spritsail, three topgallants). S furls them in reverse order. Each affected sail eases from its current deployment over 3 s, independently of trim and sails already moving. | [Preview and stage groups](ocean_v2/OceanShipPreview.tscn), [staged controller](ocean_v2/sailing/staged_sail_controller.gd), [animator](ship/sailing/sail_animator.gd) |
| S2 | After weather and deployment update each physics tick, every sail samples apparent wind at its posed center of effort, using the gathered bundle center when furled. Apparent velocity is true wind minus the ship’s linear velocity and the rotational contribution `ω × (point − COM)`. | [Apparent wind sampler](ocean_v2/sailing/sail_apparent_wind.gd) |
| S3 | In each yard’s rotation plane, a two-sided flat-plate model maximizes forward drive when the projected sail normal bisects apparent flow and bow direction. Trim is measured from the rig’s rest normal, limited to ±60° and 20°/s, and held below 0.2 m/s or within a 2° deadband. | [Trim controller](ocean_v2/sailing/automatic_sail_trim.gd) |
| S4 | Trim and propulsion share the flat-plate coefficients CL = sin(2α) and CD = 2 sin²(α). Each sail applies lift perpendicular to apparent airflow and drag along it at its sampled center of effort. Both scale with ½ρv² × sail area × deployment, using air density 1.225 kg/m³ and the full apparent speed. | [Sail aerodynamics](ocean_v2/sailing/sail_aerodynamics.gd) |
| S5 | Each visible preview sail uses its own apparent airflow and sampled trim angle. Flow across the sheet sets the side and amount of billow. Flow along it drives flutter. Both scale with deployment and fall to zero in still apparent air. The existing cloth shader, baked pin map and rig settings provide the deformation. | [Preview animator](ocean_v2/sailing/apparent_wind_sail_animator.gd), [cloth](ship/sailing/sail_cloth.gd) |

## Sampling and wind APIs

- `OceanClock.physics_time(step)` publishes one time per physics tick. `WaveSpectrum.get_snapshot(t)` returns `(kx, kz, ω, A)` and wrapped phase offsets. For steady seas, `θ = k⃗·xz − ωt + φ`, `k = 2π/λ`, `ω² = gk`, `Σ A²/2 = (Hs/4)²`, and `height = Σ A cos(θ)`. Geometry moves vertically. The normal comes from the height gradient.
- `weather.sampler.sample_surface(world_xz, simulation_time)` returns `height_m`, `normal` and world-space `water_velocity_m_s`. `sample(world_xz)` uses the current clock. Ship physics reads these CPU samples directly.
- `WeatherController.set_preset(preset, downwind)` selects a sea. Omitting the heading allows a seeded turn. Presets in **wind m/s, Hs m, peak period s** are Calm (3, 0.3, 3), Light (6, 0.8, 5), **Normal (10, 1.5, 7)**, Rough (15, 3, 9) and Storm (22, 5, 11). Initial downwind is +Z. Read `true_wind_velocity_m_s` or call `set_wind_velocity(Vector3.ZERO)` to transition to still air.
- Read `samples[sail.id]` on `ShipBody/ApparentWind` for `world_m_s`, `ship_local_m_s`, `speed_m_s`, `wind_from_bearing_rad` and the matching `trim_angle_rad`. Bearing is measured from the bow, positive to starboard, and defaults to zero when the ship-local horizontal projection vanishes. Speed is the full 3D magnitude and can reach zero.
- Each physics tick samples wind after deployment, applies forces at the same pose using `centre_offset_world_m`, then advances trim for the next tick. Fully furled sails and zero apparent wind produce zero force.
- `ShipBody/ApparentWind.true_wind_velocity_m_s` caches one world-space reading per tick. Main samples its existing ocean weather at the ship’s XZ, including gusts. The preview reads its Ocean V2 provider.

## Main ship, preview and verification

In main, W/S changes the selected ship’s target stage on the navigation HUD. The schooner has two deployment groups and the pinnace has four. Stage changes can interrupt a sail’s 3 s transition. Ship modifiers still affect the A/D rudder and X anchor. Targeting stage 0 restores capsize protection while the ship is recoverable. X can release the anchor once all sails finish furling, and W stays locked until retrieval finishes. Each ship uses the main ocean for buoyancy and wake, with per-sail aerodynamics as its sole sail thrust and passive wind alignment disabled.

**Main verification.** Before fleet integration, the pinnace passed 33 scripted checks covering stage timing, HUD updates, anchor locking, capsize protection and live sail thrust. After integration, a Vulkan run verified ship selection, cumulative W/S stages and HUD rebinding across all six ships. That run aborted at shutdown with a heap corruption error, also seen in an earlier short run. Hands-on sailing and visual checks are pending.

In the preview, `ShipBody` spawns at (0, −1, 0), placing its local +1 m design waterline at sea level. It retains the 389330 kg mass, local center of mass (0.013, 1.61368, −1.936), collision hull and 12 buoyancy samples. The clipmap follows `ShipBody`. The preview animates W/S deployment and automatic trim independently through the existing sail bones and rope attachments. Ocean V2 supplies sail forces directly. Rudder, anchor, passive wind alignment, numeric 1–6 controls, legacy wake and weather HUD are disabled.

**S1–S4 verification.** Godot parsed the sail scripts and preview scene. Pending gameplay checks include reversing W/S mid-deployment, comparing apparent wind across sails as the ship rolls, checking trim near headwind and in calm air, and observing acceleration and heel as sail groups open.

**S5 verification.** A headless check confirmed the shader inputs for signed billow, edge-on flutter, deployment scaling, sampled trim and zero-wind clearing on all ten sails. Gameplay checks are pending for visible billow reversal, flutter during deployment and cloth settling at zero apparent wind.

The ship preview ran headless and in Vulkan before O8.2. Interrupted spectrum fades still need runtime verification. Numeric CPU/GPU agreement, long-run flotation across presets and moving LOD seams remain unverified by automated tests. An isolated fixed-frame launch of legacy `main.tscn` aborted with heap corruption using both original and updated ship scripts. Both scenes exited successfully with normal timing and the original project settings.

## Next steps

1. **O9 wake** — drive a visual ship wake from hull velocity relative to sampled water.
