shader_type spatial;
render_mode cull_back, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

uniform float ocean_time = 0.0;
uniform int wave_count = 8;
uniform vec2 wave_directions[8];
uniform float wavelengths[8];
uniform float amplitudes[8];
uniform float steepness[8];
uniform vec2 wind_direction = vec2(1.0, 0.0);
uniform float wind_strength = 0.82;
uniform float wavelength_scale = 1.0;
uniform float steepness_scale = 1.0;
uniform float foam_amount = 0.46;
uniform float reflection_strength = 0.72;
uniform float crest_subsurface = 0.22;
uniform float far_distance = 1850.0;
uniform vec4 deep_color : source_color = vec4(0.035, 0.17, 0.25, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.10, 0.34, 0.40, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.075, 0.20, 0.28, 1.0);
uniform vec4 zenith_color : source_color = vec4(0.30, 0.50, 0.63, 1.0);
uniform vec4 foam_color : source_color = vec4(0.72, 0.84, 0.84, 1.0);
uniform vec4 sun_color : source_color = vec4(1.0, 0.78, 0.50, 1.0);
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;

varying float crest_signal;
varying float lod_distance;
varying vec3 world_position;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_position = world;
	lod_distance = UV2.x;
	vec2 p = world.xz;
	vec2 wind = normalize(wind_direction);
	float lod_cell = 0.5 * exp2(UV2.x);
	vec3 displacement = vec3(0.0);
	vec3 tangent_x = vec3(1.0, 0.0, 0.0);
	vec3 tangent_z = vec3(0.0, 0.0, 1.0);
	float crest = 0.0;
	for (int i = 0; i < 8; i++) {
		if (i >= wave_count) { break; }
		float wl = max(wavelengths[i] * wavelength_scale, 0.01);
		float k = 6.2831853 / wl;
		vec2 authored = normalize(wave_directions[i]);
		vec2 dir = normalize(mix(authored, wind, clamp(wind_strength * 0.35, 0.0, 0.8)));
		float lod_fade = smoothstep(lod_cell * 1.5, lod_cell * 3.0, wl);
		float distance_fade = 1.0 - smoothstep(far_distance * 0.72, far_distance, distance(CAMERA_POSITION_WORLD, world));
		float fade = lod_fade * distance_fade;
		float a = amplitudes[i] * fade * (0.72 + 0.28 * clamp(wind_strength, 0.0, 1.5));
		float q = min(steepness[i] * steepness_scale, 0.85) / max(k * a * float(wave_count), 0.001);
		float phase = k * dot(dir, p) - ocean_time * sqrt(9.81 / k) * (0.32 + 0.86 * clamp(wind_strength, 0.0, 1.5));
		float s = sin(phase);
		float c = cos(phase);
		displacement += vec3(q * a * dir.x * c, a * s, q * a * dir.y * c);
		tangent_x += vec3(-q*a*k*dir.x*dir.x*s, a*k*dir.x*c, -q*a*k*dir.x*dir.y*s);
		tangent_z += vec3(-q*a*k*dir.x*dir.y*s, a*k*dir.y*c, -q*a*k*dir.y*dir.y*s);
		crest += c * a * k * fade;
	}
	VERTEX += displacement;
	NORMAL = normalize(cross(tangent_z, tangent_x));
	crest_signal = crest;
}

void fragment() {
	float depth_raw = texture(depth_texture, SCREEN_UV).r;
	vec4 scene_view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth_raw, 1.0);
	float scene_depth = -scene_view.z / max(scene_view.w, 0.0001);
	float water_depth = max(scene_depth - (-VERTEX.z), 0.0);
	float depth_mix = smoothstep(0.35, 26.0, water_depth);
	vec3 water = mix(shallow_color.rgb, deep_color.rgb, depth_mix);
	float view_distance = length(VERTEX);
	float far_fade = smoothstep(far_distance * 0.55, far_distance, view_distance);
	float shore_fade = smoothstep(0.04, 2.8, water_depth);
	float crest = smoothstep(0.12, 0.48, crest_signal);
	float foam = clamp((crest * 0.7 + (1.0 - shore_fade) * 0.45) * foam_amount, 0.0, 0.88);
	vec3 n = normalize(NORMAL + vec3(sin(world_position.x * 0.37 + ocean_time * 0.7), 0.0, cos(world_position.z * 0.31 - ocean_time * 0.6)) * 0.035);
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - world_position);
	float fresnel = pow(1.0 - max(dot(n, view_dir), 0.0), 5.0);
	vec3 reflected = reflect(-view_dir, n);
	float sky_y = clamp(reflected.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 sky = mix(horizon_color.rgb, zenith_color.rgb, smoothstep(0.0, 0.9, sky_y));
	float crest_sss = crest * crest_subsurface * clamp(dot(normalize(vec3(0.2, 1.0, 0.1)), view_dir), 0.0, 1.0);
	ALBEDO = mix(water, foam_color.rgb, foam * shore_fade);
	ALBEDO = mix(ALBEDO, horizon_color.rgb, far_fade);
	ALBEDO = mix(ALBEDO, shallow_color.rgb * 1.5, crest_sss);
	ROUGHNESS = mix(0.16, 0.32, foam);
	METALLIC = 0.0;
	SPECULAR = 0.82;
	BACKLIGHT = vec3(0.15, 0.40, 0.48) * crest_sss;
	RADIANCE = vec4(sky, fresnel * reflection_strength * (1.0 - foam));
	EMISSION = sun_color.rgb * pow(max(dot(reflect(-normalize(vec3(0.3, 0.8, 0.4)), n), view_dir), 0.0), 180.0) * 0.035;
	ALPHA = 1.0;
}
