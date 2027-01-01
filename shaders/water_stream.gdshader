shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_opaque;
// Flat painted water. UV.x runs from bank to bank (0..1, or centre to rim for
// pools when "pool" is on) and UV.y runs along the flow.

uniform float flow_speed : hint_range(0.0, 3.0) = 0.75;
uniform bool pool = false;
uniform vec3 tint : source_color = vec3(1.0); // darkens the water at night

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float t = TIME * flow_speed;
	float edge = pool ? UV.x : abs(UV.x * 2.0 - 1.0);
	vec2 flow = pool ? UV2 * vec2(1.3, 2.6) + vec2(t * 0.3, 0.0) : vec2(UV.x * 7.0, UV.y * 0.85 - t * 1.3);
	float a = noise(flow);
	float b = noise(flow * vec2(2.3, 1.7) + vec2(3.1, -t * 0.5));
	vec3 col = mix(vec3(0.27, 0.43, 0.48), vec3(0.36, 0.53, 0.55), smoothstep(0.35, 0.65, a));
	col = mix(col, vec3(0.40, 0.58, 0.58), smoothstep(0.55, 0.95, edge));
	col = mix(col, vec3(0.66, 0.79, 0.77), smoothstep(0.70, 0.76, b) * (1.0 - smoothstep(0.80, 0.86, b)) * 0.8);
	col = mix(col, vec3(0.22, 0.31, 0.33), smoothstep(0.90, 1.0, edge) * 0.7);
	float foam = smoothstep(0.82, 0.88, edge) * (1.0 - smoothstep(0.90, 0.95, edge)) * step(0.58, b);
	col = mix(col, vec3(0.80, 0.87, 0.84), foam * 0.7);
	ALBEDO = pow(col, vec3(2.2)) * tint;
}
