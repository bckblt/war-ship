shader_type spatial;
render_mode world_vertex_coords, depth_draw_always, diffuse_lambert, specular_schlick_ggx;

group_uniforms Interface;
uniform float water_ior : hint_range(1.0, 2.0, 0.001) = 1.333;
uniform float fresnel_f0 : hint_range(0.0, 0.16, 0.0001) = 0.0204;
uniform float base_roughness : hint_range(0.01, 1.0) = 0.06;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;

group_uniforms WaterColumn;
// RGB absorption coefficients in inverse meters, in linear color space.
uniform vec3 absorption_per_m = vec3(0.38, 0.105, 0.048);
uniform vec3 deep_water_color : source_color = vec3(0.025, 0.19, 0.29);
uniform float refraction_distance_m : hint_range(1.0, 200.0) = 96.0;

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

group_uniforms Simulation;
uniform int wave_count;
uniform vec4 wave_coefficients[32]; // k.x, k.z, angular frequency, amplitude
uniform float phase_offsets_rad[32]; // Clock snapshot: wrapped initial phase minus omega*t
uniform float fade_starts_m[32];
uniform vec2 center_xz;
uniform float simulation_time_s;
instance uniform vec2 inner_shift_m = vec2(0.0);
group_uniforms;
uniform sampler2D opaque_color : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D opaque_depth : hint_depth_texture, repeat_disable, filter_nearest;
varying vec2 surface_xz;
varying float crest_indicator;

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
	crest_indicator = 0.0;
	vec2 gradient = vec2(0.0);
	for (int i = 0; i < wave_count; i++) {
		float weight = 1.0;
		float dw_dr = 0.0;
		float fade_start = fade_starts_m[i];
		if (radius > fade_start) {
			if (radius >= 2.0 * fade_start) {
				continue;
			}
			float u = (radius - fade_start) / fade_start;
			weight = 1.0 - u * u * (3.0 - 2.0 * u);
			dw_dr = -6.0 * u * (1.0 - u) / fade_start;
		}
		vec4 wave = wave_coefficients[i];
		float phase = dot(wave.xy, world_xz) + phase_offsets_rad[i];
		float elevation = wave.w * cos(phase);
		height += weight * elevation;
		// Crest steepness uses |k| * H * cos(phase), with wave height H = 2A.
		crest_indicator += 2.0 * length(wave.xy) * weight * elevation;
		gradient -= weight * wave.w * sin(phase) * wave.xy;
		gradient += elevation * dw_dr * radius_gradient;
	}
	VERTEX.y += height;
	NORMAL = normalize(vec3(-gradient.x, 1.0, -gradient.y));
	surface_xz = world_xz;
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

// Reconstruct opaque geometry in view space. A cleared reverse-Z texel represents sky.
bool opaque_point(vec2 uv, mat4 inv_proj, out vec3 position) {
	float depth = textureLod(opaque_depth, uv, 0.0).r;
	if (depth <= 0.0) {
		return false;
	}
	vec4 view = inv_proj * vec4(uv * 2.0 - 1.0, mix(CLIP_SPACE_FAR, 1.0, depth), 1.0);
	position = view.xyz / view.w;
	return true;
}

bool project_uv(vec3 position, mat4 proj, out vec2 uv) {
	vec4 clip = proj * vec4(position, 1.0);
	if (clip.w <= 0.0) {
		return false;
	}
	uv = clip.xy / clip.w * 0.5 + 0.5;
	return all(greaterThanEqual(uv, vec2(0.0))) && all(lessThan(uv, vec2(1.0)));
}

bool submerged(vec3 hit, vec3 surface, vec3 normal) {
	return hit.z < surface.z && dot(hit - surface, normal) < 0.0;
}

float refracted_path(vec3 surface, vec3 ray, vec3 normal, vec2 screen_uv,
		mat4 proj, mat4 inv_proj, out vec2 hit_uv) {
	float near_t = 0.0;
	for (int i = 1; i <= 10; i++) {
		float step_ratio = float(i) / 10.0;
		float far_t = refraction_distance_m * step_ratio * step_ratio;
		vec3 probe = surface + ray * far_t;
		vec2 uv;
		vec3 hit;
		if (!project_uv(probe, proj, uv)) {
			break;
		}
		if (opaque_point(uv, inv_proj, hit) && probe.z <= hit.z) {
			// Refine the first depth crossing. At a silhouette the ray can pass
			// behind a foreground object without intersecting its visible surface.
			for (int j = 0; j < 5; j++) {
				float mid = 0.5 * (near_t + far_t);
				probe = surface + ray * mid;
				vec2 mid_uv;
				vec3 mid_hit;
				if (project_uv(probe, proj, mid_uv) && opaque_point(mid_uv, inv_proj, mid_hit)
						&& probe.z <= mid_hit.z) {
					far_t = mid;
					hit = mid_hit;
					uv = mid_uv;
				} else {
					near_t = mid;
				}
			}
			if (submerged(hit, surface, normal) &&
					distance(hit, surface + ray * far_t) <= max(0.08, 0.015 * far_t)) {
				hit_uv = uv;
				return distance(hit, surface);
			}
			break;
		}
		near_t = far_t;
	}
	// At screen edges or disocclusions, use only a validated undistorted hit.
	vec3 fallback;
	hit_uv = screen_uv;
	if (opaque_point(screen_uv, inv_proj, fallback) && submerged(fallback, surface, normal)) {
		return distance(fallback, surface);
	}
	return -1.0;
}

void fragment() {
	vec3 macro_normal = normalize(NORMAL);
	vec3 world_normal = mat3(INV_VIEW_MATRIX) * macro_normal;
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
	vec3 ray = refract(-VIEW, NORMAL, 1.0 / water_ior);
	vec2 hit_uv;
	float path_m = refracted_path(VERTEX, ray, macro_normal, SCREEN_UV,
			PROJECTION_MATRIX, INV_PROJECTION_MATRIX, hit_uv);
	vec3 transmission = vec3(0.0);
	vec3 incoming = vec3(0.0);
	if (path_m >= 0.0) {
		transmission = exp(-max(absorption_per_m, vec3(0.0)) * path_m);
		incoming = textureLod(opaque_color, hit_uv, 0.0).rgb;
	}

	float through_interface = (1.0 - fresnel) * (1.0 - metallic);
	vec3 water_albedo = deep_water_color * (1.0 - transmission) * through_interface;
	ALBEDO = mix(water_albedo, foam_color, foam);
	// The screen already contains lit radiance. Composite only the light reaching
	// us from the submerged hit through Godot's unlit additive channel.
	EMISSION = incoming * transmission * through_interface * (1.0 - foam);
	METALLIC = metallic * (1.0 - foam);
	ROUGHNESS = mix(base_roughness, foam_roughness, foam);
	// Godot's dielectric GGX uses F0 = 0.16 * SPECULAR² for sky and direct lights.
	SPECULAR = sqrt(fresnel_f0 / 0.16);
}
