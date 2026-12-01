shader_type particles;
// Rain streaks in a box around the camera. Purely procedural, no readback.

uniform vec3 center = vec3(0.0);
uniform float radius = 22.0;
uniform float height = 26.0;
uniform float fall_speed = 14.0;
uniform vec2 wind_drift = vec2(0.0);
uniform float amount = 1.0; // 0..1 fraction of the particle budget that is visible.
uniform float streak = 0.5;

float hash(uint x) {
	x ^= x >> 16u; x *= 0x7feb352du;
	x ^= x >> 15u; x *= 0x846ca68bu;
	x ^= x >> 16u;
	return float(x) / 4294967295.0;
}

void start() {
	uint seed = RANDOM_SEED + uint(TIME * 60.0) * 9781u + uint(INDEX) * 6271u;
	vec3 offset = vec3(hash(seed) - 0.5, 0.0, hash(seed + 1u) - 0.5) * 2.0 * radius;
	float y = hash(seed + 2u) * height;
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = center + offset + vec3(0.0, y - 4.0, 0.0);
	VELOCITY = vec3(wind_drift.x, -fall_speed * (0.85 + 0.3 * hash(seed + 3u)), wind_drift.y);
	// Stable per-particle rank so lowering `amount` removes the same particles.
	CUSTOM = vec4(0.0, 0.0, float(INDEX) / float(max(NUMBER, 1u)), 0.0);
	ACTIVE = true;
}

void process() {
	TRANSFORM[3].xyz += VELOCITY * DELTA;
	vec3 rel = TRANSFORM[3].xyz - center;
	// Recycle particles that left the box (fell below or drifted out).
	if (rel.y < -4.0 || abs(rel.x) > radius || abs(rel.z) > radius) {
		uint seed = RANDOM_SEED + uint(TIME * 60.0) * 7919u + uint(INDEX) * 6271u;
		TRANSFORM[3].xyz = center + vec3((hash(seed) - 0.5) * 2.0 * radius, height - 4.0, (hash(seed + 1u) - 0.5) * 2.0 * radius);
	}
	float visible = step(CUSTOM.z, amount);
	COLOR = vec4(1.0, 1.0, 1.0, visible);
	float s = 0.02 * visible;
	TRANSFORM[0].xyz = vec3(s, 0.0, 0.0);
	TRANSFORM[1].xyz = vec3(0.0, streak, 0.0);
	TRANSFORM[2].xyz = vec3(0.0, 0.0, s);
}
