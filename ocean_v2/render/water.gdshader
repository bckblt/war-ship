shader_type spatial;
render_mode world_vertex_coords, depth_draw_opaque, diffuse_lambert, specular_schlick_ggx;

group_uniforms Interface;
uniform float fresnel_f0 : hint_range(0.0, 0.16, 0.0001) = 0.0204;
uniform float base_roughness : hint_range(0.01, 1.0) = 0.06;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform vec3 deep_water_color : source_color = vec3(0.025, 0.19, 0.29);

group_uniforms MicroNormals;
uniform float layer_1_wavelength_m : hint_range(0.25, 2.0, 0.01) = 1.28;
uniform float layer_1_heading_deg : hint_range(-180.0, 180.0) = 17.0;
uniform float layer_1_slope : hint_range(0.0, 0.25, 0.001) = 0.052;
uniform float layer_2_wavelength_m : hint_range(0.25, 2.0, 0.01) = 0.39;
uniform float layer_2_heading_deg : hint_range(-180.0, 180.0) = -38.0;
uniform float layer_2_slope : hint_range(0.0, 0.25, 0.001) = 0.029;
uniform float fade_distance_wavelengths : hint_range(10.0, 400.0) = 135.0;

group_uniforms CrestFoam;
uniform float foam_crest_start : hint_range(0.0, 1.0, 0.005) = 0.10;
uniform float foam_crest_full : hint_range(0.0, 1.0, 0.005) = 0.25;
uniform vec3 foam_color : source_color = vec3(0.98, 0.96, 0.90);
uniform float foam_roughness : hint_range(0.0, 1.0) = 0.65;
uniform float foam_max_opacity : hint_range(0.0, 0.85, 0.01) = 0.85;
uniform float foam_patch_size_m : hint_range(0.1, 10.0, 0.1) = 1.8;
uniform vec2 foam_drift_m_s = vec2(0.06, 0.24);
uniform float foam_detail_fade_m : hint_range(5.0, 300.0) = 65.0;

const int SPECTRUM_BINS = 32;
group_uniforms Simulation;
uniform int lod_bins[7];
uniform int overlap_count;
uniform vec4 wave_coefficients[SPECTRUM_BINS]; // k.x, k.z, angular frequency, amplitude
uniform float phase_offsets_rad[SPECTRUM_BINS]; // Clock snapshot: wrapped initial phase minus omega*t
uniform float fade_starts_m[SPECTRUM_BINS];
uniform sampler2D overlapping_waves : filter_nearest, repeat_disable;
uniform vec2 center_xz;
uniform float simulation_time_s;
instance uniform vec2 inner_shift_m = vec2(0.0);
instance uniform int lod_level = 0;
group_uniforms HullMasks;
uniform int hull_count = 0;
uniform vec4 hull_rows[24]; // Three world-to-mask rows per ship.
uniform sampler2DArray hull_sections : filter_nearest, repeat_disable;
group_uniforms;
varying vec3 surface_world;
varying float crest_indicator;

void add_wave(vec4 wave, float phase_offset, float fade_start, vec2 world_xz,
		float radius, vec2 radius_gradient, inout float height, inout vec2 gradient, inout float crest) {
	float weight = 1.0;
	float dw_dr = 0.0;
	if (radius > fade_start) {
		float u = (radius - fade_start) / fade_start;
		weight = 1.0 - u * u * (3.0 - 2.0 * u);
		dw_dr = -6.0 * u * (1.0 - u) / fade_start;
	}
	float phase = dot(wave.xy, world_xz) + phase_offset;
	float elevation = wave.w * cos(phase);
	height += weight * elevation;
	// Crest steepness uses |k| * H * cos(phase), with wave height H = 2A.
	crest += 2.0 * length(wave.xy) * weight * elevation;
	gradient -= weight * wave.w * sin(phase) * wave.xy;
	gradient += elevation * dw_dr * radius_gradient;
}

void vertex() {
	// Move the hole to the finer grid's snapped origin. The first four rows
	// absorb the sub-cell offset while the outer edge stays on its own lattice.
	vec2 local_cells = (VERTEX.xz - MODEL_MATRIX[3].xz) / MODEL_MATRIX[0].x;
	float grid_radius = max(abs(local_cells.x), abs(local_cells.y));
	VERTEX.xz += inner_shift_m * (1.0 - smoothstep(64.0, 68.0, grid_radius));

	vec2 world_xz = VERTEX.xz;
	vec2 offset = world_xz - center_xz;
	float radius = max(abs(offset.x), abs(offset.y));
	vec2 radius_gradient = abs(offset.x) > abs(offset.y)
			? vec2(sign(offset.x), 0.0) : vec2(0.0, sign(offset.y));
	float height = 0.0;
	float crest = 0.0;
	vec2 gradient = vec2(0.0);
	// Within each spectrum, wavelengths decrease in bin order.
	for (int bin = 0; bin < lod_bins[lod_level]; bin++) {
		float fade_start = fade_starts_m[bin];
		if (radius >= 2.0 * fade_start) {
			break;
		}
		add_wave(wave_coefficients[bin], phase_offsets_rad[bin], fade_start, world_xz,
				radius, radius_gradient, height, gradient, crest);
	}
	for (int row = 0; row < overlap_count; row++) {
		int count = int(texelFetch(overlapping_waves, ivec2(2 * SPECTRUM_BINS + lod_level, row), 0).r);
		for (int bin = 0; bin < count; bin++) {
			ivec2 cell = ivec2(2 * bin, row);
			vec2 phase_fade = texelFetch(overlapping_waves, cell + ivec2(1, 0), 0).xy;
			if (radius >= 2.0 * phase_fade.y) {
				break;
			}
			add_wave(texelFetch(overlapping_waves, cell, 0), phase_fade.x, phase_fade.y, world_xz,
					radius, radius_gradient, height, gradient, crest);
		}
	}
	VERTEX.y += height;
	crest_indicator = crest;
	NORMAL = normalize(vec3(-gradient.x, 1.0, -gradient.y));
	surface_world = VERTEX;
}

// Optical slopes only. Each layer contains two nearby wavelengths and headings.
vec2 ripple_slope(vec2 xz, float wavelength, float heading, float distance_m) {
	vec2 direction = vec2(sin(heading), cos(heading));
	float cycles = dot(direction, xz) / wavelength;
	float pixel_fade = 1.0 - smoothstep(0.20, 0.50, fwidth(cycles));
	float end_m = wavelength * fade_distance_wavelengths;
	float distance_fade = 1.0 - smoothstep(0.5 * end_m, end_m, distance_m);
	float omega = sqrt(9.81 * TAU / wavelength);
	return direction * cos(TAU * cycles - omega * simulation_time_s) * pixel_fade * distance_fade;
}

vec2 ripple_layer(vec2 xz, float wavelength, float heading_deg, float slope, float distance_m) {
	float heading = radians(heading_deg);
	vec2 primary = ripple_slope(xz, wavelength, heading, distance_m);
	vec2 secondary = ripple_slope(xz, clamp(wavelength * 0.78, 0.25, 2.0),
			heading + 0.31, distance_m);
	return slope * (0.65 * primary + 0.35 * secondary);
}

float foam_hash(ivec2 cell) {
	uvec2 p = uvec2(cell);
	uint h = (p.x * 1597334677u) ^ (p.y * 3812015801u);
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float((h ^ (h >> 13u)) >> 8u) / 16777216.0;
}

// Fade each noise band to its spatial mean as its cells become unresolved.
float foam_noise(vec2 uv, float pixel_width, float distance_m, float fade_end_m) {
	float detail = (1.0 - smoothstep(0.25, 0.75, pixel_width))
			* (1.0 - smoothstep(0.5 * fade_end_m, fade_end_m, distance_m));
	if (detail <= 0.0) {
		return 0.5;
	}
	ivec2 cell = ivec2(floor(uv));
	vec2 f = fract(uv);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(foam_hash(cell), foam_hash(cell + ivec2(1, 0)), f.x);
	float b = mix(foam_hash(cell + ivec2(0, 1)), foam_hash(cell + ivec2(1, 1)), f.x);
	return mix(0.5, mix(a, b, f.y), detail);
}

float crest_foam(vec2 xz, float crest, float distance_m) {
	float pixel_width = max(length(dFdx(xz)), length(dFdy(xz))) / foam_patch_size_m;
	float onset = min(foam_crest_start, foam_crest_full);
	float full = max(max(foam_crest_start, foam_crest_full), onset + 0.0001);
	float coverage = smoothstep(onset, full, crest);
	if (coverage <= 0.0 || foam_max_opacity <= 0.0) {
		return 0.0;
	}
	vec2 uv = (xz - foam_drift_m_s * simulation_time_s) / foam_patch_size_m;
	float patches = foam_noise(uv, pixel_width, distance_m, 4.0 * foam_detail_fade_m);
	vec2 fine_uv = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * uv * 5.0;
	float grain = foam_noise(fine_uv, 5.0 * pixel_width, distance_m, foam_detail_fade_m);
	float breakup = smoothstep(0.36, 0.64, mix(patches, grain, 0.35) + 0.15 * coverage);
	return foam_max_opacity * coverage * breakup;
}

void fragment() {
	vec4 world_pos = vec4(surface_world, 1.0);
	for (int i = 0; i < hull_count; i++) {
		int r = 3 * i;
		vec3 p = vec3(dot(hull_rows[r], world_pos), dot(hull_rows[r + 1], world_pos),
				dot(hull_rows[r + 2], world_pos));
		if (all(greaterThan(p, vec3(0.0))) && all(lessThan(p, vec3(1.0)))) {
			vec2 sides = textureLod(hull_sections, vec3(p.zy, float(i)), 0.0).rg;
			if (p.x > sides.x && p.x < sides.y) {
				discard;
			}
		}
	}
	vec2 surface_xz = surface_world.xz;
	vec3 world_normal = mat3(INV_VIEW_MATRIX) * normalize(NORMAL);
	float distance_m = length(VERTEX);
	float foam = crest_foam(surface_xz, crest_indicator, distance_m);
	vec2 slope = ripple_layer(surface_xz, layer_1_wavelength_m, layer_1_heading_deg,
			layer_1_slope, distance_m);
	slope += ripple_layer(surface_xz, layer_2_wavelength_m, layer_2_heading_deg,
			layer_2_slope, distance_m);
	world_normal.xz -= slope * world_normal.y;
	NORMAL = normalize(mat3(VIEW_MATRIX) * world_normal);

	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = fresnel_f0 + (1.0 - fresnel_f0) * pow(1.0 - nv, 5.0);
	vec3 water_albedo = deep_water_color * (1.0 - fresnel) * (1.0 - metallic);
	ALBEDO = mix(water_albedo, foam_color, foam);
	METALLIC = metallic * (1.0 - foam);
	ROUGHNESS = mix(base_roughness, foam_roughness, foam);
	// Godot's dielectric GGX uses F0 = 0.16 * SPECULAR² for sky and direct lights.
	SPECULAR = sqrt(fresnel_f0 / 0.16);
}
