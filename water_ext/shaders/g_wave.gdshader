shader_type spatial;
render_mode depth_draw_always, world_vertex_coords;
uniform vec3 color: source_color;
uniform vec3 crest_color: source_color;

uniform float sampling_distance = 0.01;
uniform sampler2D foam_map_near: repeat_disable;
uniform sampler2D foam_map_far: repeat_disable;
uniform sampler2D depth_texture: hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D screen_texture: hint_screen_texture, repeat_disable;
uniform float absorption_strength = 0.5;
uniform vec3 color_absorption = vec3(1.3, 0.4, 0.6);
uniform sampler2D i_noise_texture;
uniform sampler2D noise: repeat_enable, filter_linear_mipmap;
uniform float noise_intensity = 0.05;
uniform sampler2D noise_normal_texture: hint_normal, repeat_enable, filter_linear_mipmap;

uniform vec2 foam_center;
uniform float foam_coverage;
uniform float foam_coverage_far;
uniform sampler2D sea_foam: repeat_enable;
varying float camera_dist;
varying vec2 foam_uv_near;
varying vec2 foam_uv_far;
varying vec2 world_xz;
uniform vec3 horizon_color: source_color;
varying float h_dist;
uniform bool far_foam_enabled = true;
uniform bool near_foam_enabled = true;
uniform bool depth_foam_enabled = true;
uniform float time = -1.0;
uniform bool use_fft = false;
uniform sampler2DArray fft_displacement : repeat_enable, filter_linear;
uniform sampler2DArray fft_normals : repeat_enable, filter_linear;
uniform vec3 fft_tile_lengths = vec3(256.0, 64.0, 16.0);
uniform vec3 fft_displacement_scales = vec3(1.0);
uniform vec3 fft_normal_scales = vec3(1.0);
uniform float fft_visual_limit = 0.025; // Cap on the visual-only (third) cascade displacement.
uniform float ocean_level = 0.0;

group_uniforms Appearance;
uniform vec3 deep_color: source_color = vec3(0.012, 0.06, 0.12);      // Water seen through a thick column.
uniform vec3 shallow_color: source_color = vec3(0.03, 0.2, 0.25);     // Water seen through a thin column.
uniform float color_depth_rate: hint_range(0.0, 2.0) = 0.25;          // How fast shallow turns into deep, per metre.
uniform float scatter_strength: hint_range(0.0, 2.0) = 0.8;
uniform float fresnel_power: hint_range(1.0, 8.0) = 5.0;
uniform float fresnel_strength: hint_range(0.0, 1.0) = 0.35;         // Extra sky tint at grazing angles.
uniform float base_roughness: hint_range(0.01, 0.5) = 0.06;          // Sets the size of the sun highlight.
uniform float distance_roughness: hint_range(0.0, 0.5) = 0.2;        // Roughens far water to avoid sparkle aliasing.
uniform float sun_specular: hint_range(0.0, 1.0) = 0.6;
uniform float normal_strength: hint_range(0.0, 3.0) = 1.0;
uniform float fine_normal_fade_start = 80.0;                          // Visual cascade normals fade out with distance.
uniform float fine_normal_fade_end = 250.0;
uniform float max_emission: hint_range(0.5, 4.0) = 1.5;               // Caps brightness.
group_uniforms;

group_uniforms FFTFoam;
uniform float fft_foam_intensity: hint_range(0.0, 2.0) = 1.0;
uniform float fft_foam_low: hint_range(0.0, 1.0) = 0.15;   // Accumulated foam below this is hidden.
uniform float fft_foam_high: hint_range(0.0, 1.0) = 0.75;  // Accumulated foam above this is fully white.
uniform float fft_foam_patch_size = 53.0;                  // Metres; large-scale patchiness of whitecaps.
group_uniforms;

uniform int wake_count = 0;
uniform vec4 wake_points[192]; // x, z, radius, strength (world space)

uniform int hull_count = 0;
uniform vec4 hull_rows[24];
uniform sampler2DArray hull_sections : filter_nearest, repeat_disable;

group_uniforms WaveData;
uniform float wave_angles[16];
uniform float wave_amplitudes[16];
uniform float wave_wavelengths[16];
uniform float wave_speeds[16];
uniform float wave_steepnesses[16];
uniform int wave_count;

group_uniforms Pattern;
uniform sampler2D amplitude_noise_texture: repeat_enable;
uniform float disp_noise_uv: hint_range(0,500) = 160.0;
uniform float smoothstep_low: hint_range(0,1) = 0.2;
uniform float smoothstep_high: hint_range(0,1) = 0.75;
uniform float amplitude_effect:hint_range(0, 1) = 0.7;

group_uniforms Warp;
uniform float warp_uv_x = 40.0;
uniform float warp_uv_y = 500.0;
uniform float warp_speed:hint_range(0, 0.01) = 0.005;
uniform vec2 warp_strength = vec2(15.0,10.0);

vec3 gerstner(vec2 pos, float angle, float amplitude, float wavelength, float speed, float steepness,
 inout int noise_to_sample) {
	float wave_time = time < 0.0 ? TIME : time;
	angle=radians(angle);
	vec2 direction = normalize(vec2(sin(-angle), cos(angle)));
	
	// Amplitude noise
    float noise_a = texture(amplitude_noise_texture, pos/disp_noise_uv).r;
	float amplitude_noise = smoothstep(smoothstep_low, smoothstep_high,noise_a) * amplitude_effect + 1.0 - amplitude_effect;
	amplitude *= amplitude_noise;
	
	// Domain warping
	float pos_warp_x = texture(amplitude_noise_texture, pos / warp_uv_x + vec2(wave_time * warp_speed)).r;
	float pos_warp_y = texture(amplitude_noise_texture, pos / warp_uv_y + vec2(wave_time * warp_speed)).r;
	
	vec2 pos_warp = vec2(pos_warp_x, pos_warp_y);
	pos_warp = (pos_warp * 2.0 - 1.0) * warp_strength;
	vec2 warped_pos = pos + pos_warp;

	float frequency = TAU / wavelength;
	float phase = (wave_time * speed + dot(direction, warped_pos)) * frequency;
	vec3 displacement;
	displacement.y = sin(phase) * amplitude;
	displacement.xz = direction * cos(phase) * steepness;
	
	if(noise_to_sample > 0){
		float noise_value = texture(noise, pos * 0.2 + wave_time * direction * 0.2).r;
		displacement.y += noise_value * noise_intensity - noise_intensity/2.0;
		noise_to_sample--;
	}
	
	return displacement;
}

vec3 wave(vec2 pos, int noise_samples) {
	int noise_num = noise_samples;
	vec3 displacement = vec3(0);
	for(int i = 0; i < wave_count; i++) {
		displacement += gerstner(pos, wave_angles[i], wave_amplitudes[i], wave_wavelengths[i],
		wave_speeds[i], wave_steepnesses[i], noise_num);
	}
		
		//float flat_point_distance = distance(pos, flat_point);
		//if(flat_point_distance < 100.0) {
			//float inten =  smoothstep(5,100, flat_point_distance);
			//displacement *= inten;
		//}
	
	return displacement;
}

// Maybe not worth the hassle to keep derivatives? Performance is better tho... 
//void gerstner_normal(vec2 pos, float angle, float amplitude, float frequency, float speed, float steepness,
//inout vec3 tangent_x, inout vec3 tangent_z, bool sample_noise) {
	//angle=radians(angle);
	//vec2 direction = normalize(vec2(sin(-angle), cos(angle)));
    //float phase = TIME * speed + dot(direction, pos) * frequency;
//
    //// pos.x derivatives
    //float phase_derivative_x = direction.x * frequency;
    //float tangent_x_x = direction.x * -sin(phase) * phase_derivative_x * steepness;
    //float tangent_x_y = cos(phase) * phase_derivative_x * amplitude;
    //float tangent_x_z = direction.y * steepness * -sin(phase) * phase_derivative_x;
    //tangent_x += vec3(tangent_x_x, tangent_x_y, tangent_x_z);
//
    //// pos.y derivatives
    //float phase_derivative_z = direction.y * frequency;
    //float tangent_z_x = direction.x * steepness * -sin(phase) * phase_derivative_z;
    //float tangent_z_y = cos(phase) * phase_derivative_z * amplitude;
    //float tangent_z_z = direction.y * steepness * -sin(phase) * phase_derivative_z;
    //tangent_z += vec3(tangent_z_x, tangent_z_y, tangent_z_z);
//
    //// noise derivatives
	//if (sample_noise) {
    	//vec2 noise_uv = pos * 0.2 + TIME * direction * 0.2;
	    //vec3 noise_normal = texture(noise_normal_texture, noise_uv).rgb * 2.0 - 1.0;
	    //float noise_scale = 0.64;
	    //vec2 slope = vec2(-noise_normal.x, noise_normal.y) * noise_scale;
//
	    //tangent_x.y += slope.x;
	    //tangent_z.y += slope.y;
	//}
//}
//
//vec3 wave_normal(vec2 pos) {
    //vec3 tangent_x = vec3(1.0, 0.0, 0.0);
    //vec3 tangent_z = vec3(0.0, 0.0, 1.0);
//
    //gerstner_normal(pos, 0.0, 0.7, 0.2, 1.0, 1.2, tangent_x, tangent_z, true);
    //gerstner_normal(pos, 25.0, 0.7, 0.3, 1.2, 0.8, tangent_x, tangent_z, true);
    //gerstner_normal(pos, -15, 0.2, 0.6, 1.4, 0.4, tangent_x, tangent_z, true);
    //gerstner_normal(pos, -50, 0.1, 0.6, 1.8, 0.2, tangent_x, tangent_z, true);
    //gerstner_normal(pos, 8.0, 0.1, 1.4, 2.0, 0.1, tangent_x, tangent_z, true);
//
    //return normalize(cross(tangent_z, tangent_x));
//}

vec2 create_mixed_foam(float foam_old, float foam_fresh, vec2 foam) {
	float mixed_foam_j = mix(foam_old, foam_fresh, foam.x);
	mixed_foam_j = smoothstep(0.4, 1, mixed_foam_j);
	foam.x = clamp(foam.x * mixed_foam_j, 0, 1);
	
	foam.y *= mix(foam_old, foam_fresh, foam.y);
	foam.y = smoothstep(0.4, 1, foam.y);
	
	return foam;
}

float get_through_water(vec2 uv, float depth, mat4 i_proj_mat, float vertex_z) {
	#if(CURRENT_RENDERER == RENDERER_COMPATIBILITY)
		vec3 ndc = vec3(uv, depth) * 2.0 - 1.0;
	#else
		vec3 ndc = vec3(uv  * 2.0 - 1.0, depth);
	#endif
	
	vec4 view_pos = i_proj_mat * vec4(ndc, 1);
	float through_water = -(view_pos/view_pos.w).z + vertex_z;
	
	return through_water;
}

void vertex() {
	foam_uv_near = (VERTEX.xz - foam_center) / foam_coverage + 0.5;
	foam_uv_far = (VERTEX.xz - foam_center) / foam_coverage_far + 0.5;
	world_xz = VERTEX.xz;
	h_dist = distance(VERTEX, CAMERA_POSITION_WORLD);
	camera_dist = distance(VERTEX.xz, CAMERA_POSITION_WORLD.xz);
	
	if (use_fft) {
		vec3 fft_disp = textureLod(fft_displacement, vec3(VERTEX.xz / fft_tile_lengths.x, 0.0), 0.0).xyz * fft_displacement_scales.x;
		fft_disp += textureLod(fft_displacement, vec3(VERTEX.xz / fft_tile_lengths.y, 1.0), 0.0).xyz * fft_displacement_scales.y;
		vec3 fft_fine = textureLod(fft_displacement, vec3(VERTEX.xz / fft_tile_lengths.z, 2.0), 0.0).xyz * fft_displacement_scales.z;
		fft_disp += clamp(fft_fine, vec3(-fft_visual_limit), vec3(fft_visual_limit));
		VERTEX += fft_disp;
	} else {
		VERTEX += wave(VERTEX.xz, 3);
	}
}

void fragment() {
	vec4 world_pos = INV_VIEW_MATRIX * vec4(VERTEX, 1.0);
	for (int i = 0; i < hull_count; i++) {
		int r = 3 * i;
		vec3 p = vec3(dot(hull_rows[r], world_pos), dot(hull_rows[r+1], world_pos), dot(hull_rows[r+2], world_pos));
		if (all(greaterThan(p, vec3(0.0))) && all(lessThan(p, vec3(1.0)))) {
			vec2 sides = textureLod(hull_sections, vec3(p.zy, float(i)), 0.0).rg;
			if (p.x > sides.x && p.x < sides.y) {
				discard;
			}
		}
	}
	// Analytical normals? Performance is better, but more complex to setup. :'(
	//vec3 w_normal = wave_normal(world_xz);
	//NORMAL = normalize((VIEW_MATRIX * vec4(w_normal, 0.0)).xyz);
	
	// Neighbor sampling normals
	vec2 pos_x = world_xz + vec2(sampling_distance, 0.0);
	vec2 pos_z = world_xz + vec2(0.0, sampling_distance);
	vec3 wave_current = vec3(world_xz.x, 0.0, world_xz.y) + wave(world_xz, 3);
	vec3 tangent_x = vec3(pos_x.x, 0.0, pos_x.y) + wave(pos_x, 3) - wave_current;
	vec3 tangent_z = vec3(pos_z.x, 0.0, pos_z.y) + wave(pos_z, 3) - wave_current;
	vec3 wave_normal = cross(tangent_z, tangent_x);
	if (use_fft) {
		// Slopes of all cascades add linearly, matching the summed displacement field.
		float fine_fade = 1.0 - smoothstep(fine_normal_fade_start, fine_normal_fade_end, camera_dist);
		vec2 fft_gradient = texture(fft_normals, vec3(world_xz / fft_tile_lengths.x, 0.0)).xy * fft_normal_scales.x
				+ texture(fft_normals, vec3(world_xz / fft_tile_lengths.y, 1.0)).xy * fft_normal_scales.y
				+ texture(fft_normals, vec3(world_xz / fft_tile_lengths.z, 2.0)).xy * fft_normal_scales.z * fine_fade;
		fft_gradient *= normal_strength;
		wave_normal = vec3(-fft_gradient.x, 1.0, -fft_gradient.y);
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(wave_normal, 0.0)).xyz);
	
	float h_blend = smoothstep(-1.0, 3.0, world_pos.y - ocean_level);
	vec3 mixed_color = mix(color, crest_color, h_blend);
	vec4 foam_near = texture(foam_map_near, foam_uv_near);
	vec4 foam_far = texture(foam_map_far, foam_uv_far);
	vec2 world_uv = world_xz / 15.0;
	float foam_fresh = texture(sea_foam, world_uv * 2.0).r;
	float foam_old = texture(sea_foam, world_uv * 12.0).r;

	//Near foam
	float near_g = depth_foam_enabled ? foam_near.g : 0.0;
	vec2 foam_near_mixed = create_mixed_foam(foam_old, foam_fresh, vec2(foam_near.r, near_g));
	
	// Far foam
	float far_g = depth_foam_enabled ? foam_far.g : 0.0;
	vec2 foam_far_mixed = create_mixed_foam(foam_old, foam_fresh, vec2(foam_far.r, far_g));
	
	// FFT whitecaps: foam history lives in the normal-map alpha of each physical cascade and is sampled
	// by world position, so it is continuous across clipmap LODs. Texture and patch noise break up repetition.
	vec2 fft_foam_mixed = vec2(0.0);
	if (use_fft) {
		float fft_foam = texture(fft_normals, vec3(world_xz / fft_tile_lengths.x, 0.0)).a
				+ texture(fft_normals, vec3(world_xz / fft_tile_lengths.y, 1.0)).a;
		fft_foam = smoothstep(fft_foam_low, fft_foam_high, fft_foam * fft_foam_intensity);
		float patch_noise = texture(sea_foam, world_xz / fft_foam_patch_size + vec2(0.37, 0.61)).r;
		float scale_mix = texture(sea_foam, world_xz / (fft_foam_patch_size * 2.3) + 0.5).r;
		fft_foam *= mix(0.55, 1.0, smoothstep(0.2, 0.8, mix(patch_noise, scale_mix, 0.5)));
		fft_foam_mixed = create_mixed_foam(foam_old, foam_fresh, vec2(fft_foam, 0.0));
	}

	// Foam edge fading
	float near_radius = foam_coverage * 0.5;
	float far_radius = foam_coverage_far * 0.5;
	float fade_near = near_foam_enabled ? smoothstep(near_radius * 0.7, near_radius, camera_dist) : 1.0;
	float fade_far = far_foam_enabled ? smoothstep(far_radius * 0.9, far_radius, camera_dist) : 0.0;
	vec2 foam = mix(foam_near_mixed, foam_far_mixed, fade_near);
	foam = mix(foam, vec2(0), fade_far);
	foam.x = max(foam.x, fft_foam_mixed.x);

	// Ship wake: soft world-space discs broken up by the existing foam textures.
	if (wake_count > 0) {
		float wake = 0.0;
		for (int i = 0; i < 192; i++) {
			if (i >= wake_count) {
				break;
			}
			vec4 w = wake_points[i];
			float d = distance(world_xz, w.xy) / max(w.z, 0.01);
			wake = max(wake, (1.0 - smoothstep(0.35, 1.0, d)) * w.w);
		}
		wake = smoothstep(0.25, 0.7, wake * mix(0.55, 1.15, foam_fresh));
		foam.x = max(foam.x, wake);
	}
	
	// Add foam to albedo
	mixed_color = mix(mixed_color, vec3(0.85,0.93,0.95), foam.x);
	mixed_color = mix(mixed_color, vec3(0.85,0.93,0.95), foam.y);
		
	//Refraction
	vec3 normal = normalize(NORMAL);
	vec2 dist_strength = vec2(0.025, 0.01) * 1.25;
	vec2 planned_distortion = vec2(normal.x, -normal.y) * dist_strength;
	float distance_factor = clamp(4.0 / -VERTEX.z, 0, 1);

	vec2 d_uv = SCREEN_UV + planned_distortion * distance_factor;
	float d_depth = texture(depth_texture, d_uv).r;
	
	float through_water = get_through_water(d_uv, d_depth, INV_PROJECTION_MATRIX, VERTEX.z);
	// Multiply blend with 0.8 to help with weird artifacts due to AA if needed.
	//Related to depth_texture filtering
	float blend = smoothstep(0,0.5, through_water);
	
	d_uv = SCREEN_UV + planned_distortion * distance_factor * blend;
	d_depth = texture(depth_texture, d_uv).r;
	through_water = max(get_through_water(d_uv, d_depth, INV_PROJECTION_MATRIX, VERTEX.z), 0.0);
	
	if(d_depth > 0.0) {
		vec3 tex = texture(screen_texture, d_uv).rgb;
		// Per-channel absorption of the light travelling through the water column,
		// replaced by in-scattered water colour that darkens from shallow to deep.
		vec3 transmittance = exp(-through_water * absorption_strength * color_absorption);
		vec3 scatter = mix(shallow_color, deep_color, 1.0 - exp(-through_water * color_depth_rate));
		EMISSION = tex * transmittance + scatter * (1.0 - transmittance) * scatter_strength;
	}
	
	//Intersection
	float wave_time = time < 0.0 ? TIME : time;
	float i_noise = texture(i_noise_texture, world_xz * 0.25 + TIME * 0.02).r;
	float i_width = 0.02 + sin(TIME * 0.5) * 0.02 + i_noise * 0.04;
	if(through_water > 0.0 && through_water < i_width) {
		float fade_in = smoothstep(0, 0.1 * i_width, through_water);
		float fade_out = 1.0 - smoothstep(0.8 * i_width, i_width, through_water);
		
		mixed_color = mix(mixed_color, vec3(0.6,0.8,0.85), fade_in * fade_out);
	}
	
	float horizon_fade = smoothstep(300,500, h_dist);
	float rim_fade = smoothstep(4, 20, camera_dist);
	mixed_color = mix(mixed_color, vec3(0.0), horizon_fade);
	
	ALBEDO = mixed_color;
	// Grazing-angle sky tint on top of the engine's own Fresnel reflection; foam stays unaffected.
	float fresnel = pow(1.0 - clamp(dot(normal, VIEW), 0.0, 1.0), fresnel_power);
	float foam_mask = clamp(foam.x + foam.y, 0.0, 1.0);
	EMISSION += horizon_color * fresnel * fresnel_strength * (1.0 - foam_mask);
	EMISSION = mix(EMISSION, horizon_color, horizon_fade);
	EMISSION = min(EMISSION, vec3(max_emission));
	RIM = mix(3,0, rim_fade);
	ROUGHNESS = mix(base_roughness, base_roughness + distance_roughness, smoothstep(30.0, 300.0, camera_dist));
	ROUGHNESS = mix(ROUGHNESS, 0.9, foam_mask);
	SPECULAR = mix(sun_specular, 0.0, horizon_fade);
}
