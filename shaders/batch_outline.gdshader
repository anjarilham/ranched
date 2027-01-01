shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;
// Ink line for merged meshes: grows each shape along the direction stored in
// CUSTOM0, so hard-edged boxes keep a closed outline.

uniform vec4 outline_color : source_color = vec4(0.13, 0.09, 0.05, 1.0);
uniform float outline_width : hint_range(0.0, 0.15) = 0.035;

void vertex() {
	VERTEX += CUSTOM0.xyz * outline_width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
