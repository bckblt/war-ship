shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
// Thin camera-facing rain streak, aligned with the world up axis.

uniform vec3 rain_color : source_color = vec3(0.75, 0.82, 0.88);
uniform float opacity = 0.35;

void vertex() {
	vec3 pos = MODEL_MATRIX[3].xyz;
	float width = length(MODEL_MATRIX[0].xyz);
	float len = length(MODEL_MATRIX[1].xyz);
	vec3 to_cam = normalize(INV_VIEW_MATRIX[3].xyz - pos);
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), to_cam));
	vec3 world = pos + right * VERTEX.x * width + vec3(0.0, 1.0, 0.0) * VERTEX.y * len;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	float edge = 1.0 - abs(UV.x - 0.5) * 2.0;
	float fade = smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.7, UV.y);
	ALBEDO = rain_color;
	ALPHA = edge * fade * opacity * COLOR.a;
}
