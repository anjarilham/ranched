shader_type spatial;
render_mode cull_back, blend_mix, depth_draw_opaque;

uniform vec4 deep_color : source_color = vec4(0.22, 0.44, 0.56, 0.94);
uniform vec4 shallow_color : source_color = vec4(0.42, 0.66, 0.74, 0.92);
uniform vec4 foam_color : source_color = vec4(0.86, 0.92, 0.93, 0.96);
uniform float flow_speed : hint_range(0.0, 3.0) = 0.85;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * flow_speed;
	float wave1 = sin(v_world_pos.z * 2.2 - t * 2.4 + sin(v_world_pos.x * 1.9));
	float wave2 = cos(v_world_pos.x * 3.1 + v_world_pos.z * 1.5 - t * 1.7);
	float ripple = wave1 * 0.5 + wave2 * 0.5;

	vec3 col = mix(deep_color.rgb, shallow_color.rgb, step(-0.1, ripple));
	float streak = step(0.68, sin(v_world_pos.z * 3.6 - t * 3.2 + v_world_pos.x * 2.0));
	col = mix(col, foam_color.rgb, streak * 0.55);

	ALBEDO = col;
	ALPHA = 0.92;
	ROUGHNESS = 0.25;
}
