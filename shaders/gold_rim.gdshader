shader_type spatial;
render_mode cull_front, unshaded, depth_draw_never;
// A gold line around a whole building while it is picked out. The grown shape is
// pushed back a little, so it shows round the edge and not between the parts.

uniform vec3 rim_color : source_color = vec3(1.0, 0.80, 0.32);
uniform float rim_width = 0.11;
uniform float push_back = 0.5;

void vertex() {
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX + CUSTOM0.xyz * rim_width, 1.0);
	vec4 behind = PROJECTION_MATRIX * vec4(seen.xyz + normalize(seen.xyz) * push_back, 1.0);
	POSITION = PROJECTION_MATRIX * seen;
	POSITION.z = behind.z / behind.w * POSITION.w;
}

void fragment() {
	ALBEDO = rim_color * 1.3;
}
