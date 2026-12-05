# Ocean v2 handoff

Open [OceanShipPreview.tscn](ocean_v2/OceanShipPreview.tscn) for the floating pinnace or [OceanV2.tscn](ocean_v2/OceanV2.tscn) for water alone. Keep all future prompts and reports concise and in English. Preserve the legacy `main.tscn`, ocean and sailing systems, calibrated ship physics, and original assets.

## Completed milestones

| Step | Implementation | Key files |
| --- | --- | --- |
| O1 | Instance-based, headless-compatible core. SI units, sea level Y = 0, gravity 9.81 m/s², seawater density 1025 kg/m³. The 60 Hz clock starts at zero. | [SeaState](ocean_v2/core/sea_state.gd), [OceanClock](ocean_v2/core/ocean_clock.gd) |
| O2 | JONSWAP spectrum with 32 logarithmic bins spanning 0.5–3 times peak frequency. γ = 3.3, σ = 0.07 below peak and 0.09 above. Seed 42 sets phases and directions within ±35° of downwind. | [WaveSpectrum](ocean_v2/core/wave_spectrum.gd), [WaveSampler](ocean_v2/core/wave_sampler.gd) |
| O3 | A 128 × 128 m center at 0.5 m spacing and six stitched rings snap to the follow target. Ring half-extents double from 128 to 4096 m and spacing from 1 to 32 m. | [Mesh](ocean_v2/render/clipmap_mesh.gd), [clipmap](ocean_v2/render/ocean_clipmap.gd) |
| O4 | CPU and GPU share world XZ, packed coefficients and clock-derived phase offsets. All 32 waves contribute in the center. Distant rendering attenuates undersampled waves. | [Sampler](ocean_v2/core/wave_sampler.gd), [shader](ocean_v2/render/water.gdshader) |
| O5 | Dielectric water uses IOR 1.333, metallic 0, roughness 0.06, Schlick F₀ = 0.0204, sky reflections and sun highlights. Depth-validated refraction uses RGB transmission `exp(−absorption × path_m)`. Two optical normal layers span 0.25–2 m. | [Water material](ocean_v2/render/water.gdshader) |
| O6 | Visual crest foam uses signed steepness `Σ 2·k·A·cos(θ)`, thresholds 0.10–0.25 and distance-filtered world-space noise. Warm white, roughness 0.65, maximum opacity 0.85. | [CrestFoam inspector group](ocean_v2/render/water.gdshader) |
| O7 | Manual 120 s weather transitions retain seeded wave identities and integrate changing frequency. Wind turns at ≤0.5°/s. Zero wind is supported. | [Controller](ocean_v2/core/weather_controller.gd), [weather spectrum](ocean_v2/core/weather_spectrum.gd) |
| O8 | The preview instances the original pinnace. Its optional ocean provider supplies buoyancy height, orbital velocity for drag and the chase camera’s conservative wave bound. | [Template](ship/PinnaceTemplate.tscn), [buoyancy](ship/ship_buoyancy.gd), [camera](ship/chase_camera.gd), [controls](ship/base_ship.gd) |

## Sampling and wind APIs

- `OceanClock.physics_time(step)` publishes one time per physics tick. `WaveSpectrum.get_snapshot(t)` returns `(kx, kz, ω, A)` and wrapped phase offsets. For steady seas, `θ = k⃗·xz − ωt + φ`, `k = 2π/λ`, `ω² = gk`, `Σ A²/2 = (Hs/4)²`, and `height = Σ A cos(θ)`. Geometry moves vertically. The normal comes from the height gradient.
- `weather.sampler.sample_surface(world_xz, simulation_time)` returns `height_m`, `normal` and world-space `water_velocity_m_s`. `sample(world_xz)` uses the current clock. Ship physics reads these CPU samples directly.
- `WeatherController.set_preset(preset, downwind)` selects a sea. Omitting the heading allows a seeded turn. Presets in **wind m/s, Hs m, peak period s** are Calm (3, 0.3, 3), Light (6, 0.8, 5), **Normal (10, 1.5, 7)**, Rough (15, 3, 9) and Storm (22, 5, 11). Initial downwind is +Z. Read `true_wind_velocity_m_s` or call `set_wind_velocity(Vector3.ZERO)` to transition to still air.

## Ship preview and verification

`ShipBody` spawns at (0, −1, 0), placing its local +1 m design waterline at sea level. It retains the 389330 kg mass, local center of mass (0.013, 1.61368, −1.936), collision hull and 12 buoyancy samples. The clipmap follows `ShipBody`. The preview disables sailing, rudder, anchor and legacy wake, and omits the legacy weather HUD.

The ship preview ran headless and in Vulkan. Numeric CPU/GPU agreement, long-run flotation across presets and moving LOD seams remain unverified by automated tests. An isolated fixed-frame launch of legacy `main.tscn` aborted with heap corruption using both original and updated ship scripts. Both scenes exited successfully with normal timing and the original project settings.

## Next steps

1. **O9 wake** — drive a visual ship wake from hull velocity relative to sampled water.
2. **W/S deployment** — connect W and S to deploy and reduce sail area in the v2 preview.
3. **Automatic trim** — compute apparent wind from true wind minus sail-point velocity, then trim in ship-local axes.
4. **Aerodynamic forces** — reuse the sail rig and apply forces at each sail’s center of effort. See [the existing sailing design](SAILING_DESIGN.md).
