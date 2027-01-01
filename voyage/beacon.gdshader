shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

varying float along;

void vertex() {
	along = clamp(VERTEX.y / 55.0 + 0.5, 0.0, 1.0);
}

void fragment() {
	float facing = max(0.0, dot(NORMAL, VIEW));
	float fade = 1.0 - smoothstep(0.05, 1.0, along);
	ALBEDO = vec3(1.0, 0.68, 0.22);
	ALPHA = facing * fade * 0.67;
}
