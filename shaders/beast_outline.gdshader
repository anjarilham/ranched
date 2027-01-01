shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;
// Ink line for sculpted creatures, swelling and thinning like a pen's. It grows
// along TANGENT, which the bones turn and which keeps hard edges closed.

uniform vec3 ink_color : source_color = vec3(0.045, 0.03, 0.035);
uniform float outline_width : hint_range(0.0, 0.1) = 0.017;

void vertex() {
	vec3 p = CUSTOM0.xyz;
	float swell = 0.75 + 0.55 * sin(p.x * 9.0 + p.z * 7.0) * sin(p.y * 11.0 + p.z * 5.0);
	VERTEX += normalize(TANGENT) * outline_width * swell;
}

void fragment() {
	ALBEDO = ink_color;
}
