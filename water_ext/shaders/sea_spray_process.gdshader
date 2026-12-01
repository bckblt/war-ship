shader_type particles;
// Sea spray emitter driven directly by the FFT foam history (crest compression), with no CPU readback.
// A particle (re)spawns at the best foam spot among a few random candidates around the ship.

uniform sampler2DArray fft_normals : repeat_enable, filter_linear;
uniform sampler2DArray fft_displacement : repeat_enable, filter_linear;
uniform vec3 fft_tile_lengths = vec3(256.0, 64.0, 16.0);
uniform vec3 fft_displacement_scales = vec3(0.195, 0.195, 0.17);

uniform vec3 center = vec3(0.0);   // World XZ of the ship, Y of the ocean rest level.
uniform float radius = 80.0;
uniform vec2 wind_dir = vec2(0.0, 1.0);
uniform float wind_speed = 10.0;
uniform float intensity = 1.0;
uniform float foam_threshold = 0.25; // Foam amount below which no spray is produced.
uniform float min_lifetime = 0.5;
uniform float max_lifetime = 1.5;
uniform float particle_size = 0.35;

float hash(uint x) {
	x ^= x >> 16u; x *= 0x7feb352du;
	x ^= x >> 15u; x *= 0x846ca68bu;
	x ^= x >> 16u;
	return float(x) / 4294967295.0;
}

float foam_at(vec2 xz) {
	return texture(fft_normals, vec3(xz / fft_tile_lengths.x, 0.0)).a
			+ texture(fft_normals, vec3(xz / fft_tile_lengths.y, 1.0)).a;
}

void start() {
	uint seed = RANDOM_SEED + uint(TIME * 60.0) * 9781u + uint(INDEX) * 6271u;
	vec2 best_xz = center.xz;
	float best_foam = -1.0;
	for (int i = 0; i < 4; i++) {
		float a = hash(seed + uint(i) * 3u) * TAU;
		float r = sqrt(hash(seed + uint(i) * 3u + 1u)) * radius;
		vec2 xz = center.xz + vec2(cos(a), sin(a)) * r;
		float f = foam_at(xz);
		if (f > best_foam) {
			best_foam = f;
			best_xz = xz;
		}
	}
	float r_life = hash(seed + 11u);
	float r_a = hash(seed + 12u);
	float r_b = hash(seed + 13u);

	float surface = textureLod(fft_displacement, vec3(best_xz / fft_tile_lengths.x, 0.0), 0.0).y * fft_displacement_scales.x
			+ textureLod(fft_displacement, vec3(best_xz / fft_tile_lengths.y, 1.0), 0.0).y * fft_displacement_scales.y;

	// Probabilistic emission keeps spray sparse and uneven rather than uniform.
	float strength = smoothstep(foam_threshold, foam_threshold + 0.5, best_foam) * intensity;
	float alive = step(hash(seed + 14u), strength);

	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = vec3(best_xz.x, center.y + surface + 0.1, best_xz.y);
	vec2 drift = wind_dir * wind_speed * (0.25 + 0.35 * r_a);
	VELOCITY = vec3(drift.x, 1.2 + 2.0 * r_b, drift.y) + vec3(r_a - 0.5, 0.0, r_b - 0.5);
	CUSTOM = vec4(0.0, mix(min_lifetime, max_lifetime, r_life), alive, 0.0);
	COLOR = vec4(1.0, 1.0, 1.0, 0.0);
	ACTIVE = true;
}

void process() {
	CUSTOM.x += DELTA;
	float life = CUSTOM.y;
	float t = clamp(CUSTOM.x / life, 0.0, 1.0);
	float visible = CUSTOM.z * step(CUSTOM.x, life);
	VELOCITY.y -= 9.81 * 0.35 * DELTA;
	TRANSFORM[3].xyz += VELOCITY * DELTA;
	float s = particle_size * (0.6 + 0.9 * t) * visible;
	TRANSFORM[0].xyz = vec3(s, 0.0, 0.0);
	TRANSFORM[1].xyz = vec3(0.0, s, 0.0);
	TRANSFORM[2].xyz = vec3(0.0, 0.0, s);
	COLOR.a = visible * sin(t * PI) * 0.6;
}
