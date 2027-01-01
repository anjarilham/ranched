shader_type spatial;
render_mode cull_back, blend_mix, depth_draw_opaque;

uniform vec4 deep_color : source_color = vec4(0.18, 0.31, 0.38, 0.95);
uniform vec4 shallow_color : source_color = vec4(0.28, 0.45, 0.52, 0.93);
uniform vec4 foam_color : source_color = vec4(0.72, 0.80, 0.80, 0.94);
uniform float flow_speed : hint_range(0.0, 3.0) = 0.75;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float snoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * flow_speed;
	vec2 wp = v_world_pos.xz;
	float n1 = snoise(vec2(wp.x * 1.15, wp.y * 0.55 - t * 1.1));
	float n2 = snoise(vec2(wp.x * 2.4 + 3.1, wp.y * 1.35 - t * 1.6));
	float ripple = n1 * 0.6 + n2 * 0.4;

	vec3 col = mix(deep_color.rgb, shallow_color.rgb, smoothstep(0.38, 0.62, ripple));
	float streak = smoothstep(0.76, 0.84, ripple);
	col = mix(col, foam_color.rgb, streak * 0.48);

	ALBEDO = col;
	ALPHA = 0.92;
	ROUGHNESS = 0.30;
}
