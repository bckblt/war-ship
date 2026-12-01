shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 deep_color : source_color = vec3(0.006, 0.038, 0.072);
uniform vec3 mid_color : source_color = vec3(0.012, 0.105, 0.16);
uniform vec3 horizon_color : source_color = vec3(0.12, 0.29, 0.34);
uniform vec3 foam_color : source_color = vec3(0.48, 0.69, 0.70);
uniform float wave_strength : hint_range(0.0, 1.8, 0.01) = 1.0;
uniform float current_speed : hint_range(0.0, 2.0, 0.01) = 1.0;
uniform float far_distance : hint_range(100.0, 1000.0, 10.0) = 480.0;

varying vec3 ocean_world_position;
varying vec3 ocean_world_normal;
varying float ocean_height;

const vec2 DIR_A = vec2(0.894, 0.447);
const vec2 DIR_B = vec2(-0.371, 0.928);
const vec2 DIR_C = vec2(0.259, -0.966);

void vertex() {
	vec2 p = VERTEX.xz;
	float k_a = 0.1496;
	float k_b = 0.2618;
	float k_c = 0.4833;
	float phase_a = dot(p, DIR_A) * k_a - TIME * 0.72 * current_speed;
	float phase_b = dot(p, DIR_B) * k_b - TIME * 0.98 * current_speed + 1.7;
	float phase_c = dot(p, DIR_C) * k_c - TIME * 1.28 * current_speed + 0.4;
	float sin_a = sin(phase_a);
	float cos_a = cos(phase_a);
	float sin_b = sin(phase_b);
	float cos_b = cos(phase_b);
	float sin_c = sin(phase_c);
	float cos_c = cos(phase_c);

	float amp_a = 0.63 * wave_strength;
	float amp_b = 0.26 * wave_strength;
	float amp_c = 0.075 * wave_strength;
	float steep_a = 0.56;
	float steep_b = 0.38;
	float steep_c = 0.22;

	VERTEX += vec3(DIR_A.x * steep_a * amp_a * cos_a, amp_a * sin_a, DIR_A.y * steep_a * amp_a * cos_a);
	VERTEX += vec3(DIR_B.x * steep_b * amp_b * cos_b, amp_b * sin_b, DIR_B.y * steep_b * amp_b * cos_b);
	VERTEX += vec3(DIR_C.x * steep_c * amp_c * cos_c, amp_c * sin_c, DIR_C.y * steep_c * amp_c * cos_c);

	vec3 tangent_x = vec3(1.0, 0.0, 0.0);
	vec3 tangent_z = vec3(0.0, 0.0, 1.0);
	tangent_x += vec3(-steep_a * amp_a * k_a * DIR_A.x * DIR_A.x * sin_a, amp_a * k_a * DIR_A.x * cos_a, -steep_a * amp_a * k_a * DIR_A.x * DIR_A.y * sin_a);
	tangent_z += vec3(-steep_a * amp_a * k_a * DIR_A.x * DIR_A.y * sin_a, amp_a * k_a * DIR_A.y * cos_a, -steep_a * amp_a * k_a * DIR_A.y * DIR_A.y * sin_a);
	tangent_x += vec3(-steep_b * amp_b * k_b * DIR_B.x * DIR_B.x * sin_b, amp_b * k_b * DIR_B.x * cos_b, -steep_b * amp_b * k_b * DIR_B.x * DIR_B.y * sin_b);
	tangent_z += vec3(-steep_b * amp_b * k_b * DIR_B.x * DIR_B.y * sin_b, amp_b * k_b * DIR_B.y * cos_b, -steep_b * amp_b * k_b * DIR_B.y * DIR_B.y * sin_b);
	tangent_x += vec3(-steep_c * amp_c * k_c * DIR_C.x * DIR_C.x * sin_c, amp_c * k_c * DIR_C.x * cos_c, -steep_c * amp_c * k_c * DIR_C.x * DIR_C.y * sin_c);
	tangent_z += vec3(-steep_c * amp_c * k_c * DIR_C.x * DIR_C.y * sin_c, amp_c * k_c * DIR_C.y * cos_c, -steep_c * amp_c * k_c * DIR_C.y * DIR_C.y * sin_c);

	NORMAL = normalize(cross(tangent_z, tangent_x));
	ocean_height = amp_a * sin_a + amp_b * sin_b + amp_c * sin_c;
	ocean_world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ocean_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = ocean_world_position.xz;
	float flow_a = sin(dot(p, vec2(0.93, 0.37)) * 0.052 - TIME * 0.075 * current_speed);
	float flow_b = sin(dot(p, vec2(-0.34, 0.94)) * 0.091 + TIME * 0.048 * current_speed + 1.2);
	float flow = smoothstep(-0.78, 0.78, flow_a * 0.62 + flow_b * 0.38);

	float ripple_a = sin(dot(p, vec2(0.92, 0.39)) * 1.15 - TIME * 0.94 * current_speed);
	float ripple_b = sin(dot(p, vec2(-0.31, 0.95)) * 1.48 + TIME * 0.71 * current_speed);
	vec3 n_world = normalize(ocean_world_normal + vec3(ripple_a * 0.075, 0.0, ripple_b * 0.065));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);

	float distance_fade = smoothstep(far_distance * 0.16, far_distance, distance(CAMERA_POSITION_WORLD, ocean_world_position));
	float crest = smoothstep(0.34, 0.64, ocean_height);
	float fresnel = pow(1.0 - max(dot(n_world, normalize(CAMERA_POSITION_WORLD - ocean_world_position)), 0.0), 5.0);
	float broken_foam = crest * smoothstep(-0.18, 0.62, flow_a * 0.58 + flow_b * 0.42);

	vec3 water = mix(deep_color, mid_color, 0.30 + flow * 0.16);
	water = mix(water, horizon_color, distance_fade * 0.74);
	water = mix(water, foam_color, broken_foam * 0.22);
	ALBEDO = water;
	METALLIC = 0.0;
	ROUGHNESS = mix(0.045, 0.13, (ripple_a * 0.5 + 0.5) * 0.55 + crest * 0.2);
	SPECULAR = 1.0;
	EMISSION = horizon_color * fresnel * 0.045 + foam_color * crest * 0.012;
}
