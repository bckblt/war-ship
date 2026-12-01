shader_type spatial;
render_mode world_vertex_coords, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D cloth_map : filter_nearest, repeat_disable;
uniform sampler2D cloth_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cloth_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float roughness = 1.0;
uniform float metallic = 0.0;
uniform float specular = 0.5;
uniform float normal_depth = 0.0;
instance uniform int sheet_row = 0;
instance uniform vec3 sheet_normal;
instance uniform vec2 cloth_load; // Signed billow and alternating flap amplitudes, world metres.

void vertex() {
	vec3 sheet = texelFetch(cloth_map, ivec2(VERTEX_ID, sheet_row), 0).rgb;
	float phase = TIME * 2.1 + float(sheet_row) * 1.73;
	float ripple = sin(phase + sheet.x * 5.0 - sheet.y * 3.0);
	float flap = sin(phase * 3.7 - sheet.y * 9.0 + sheet.x * 4.0 + 0.6 * ripple);
	VERTEX += sheet_normal * sheet.b * (cloth_load.x * (1.0 + 0.09 * ripple) + cloth_load.y * flap);
}

void fragment() {
	ALBEDO = tint.rgb * texture(cloth_albedo, UV).rgb;
	ROUGHNESS = roughness;
	METALLIC = metallic;
	SPECULAR = specular;
	NORMAL_MAP = texture(cloth_normal, UV).rgb;
	NORMAL_MAP_DEPTH = normal_depth;
}
