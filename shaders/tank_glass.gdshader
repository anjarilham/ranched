shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
// A glass tank in the Lab: clear in the middle, pale at its edges, with flat
// bands of shine, and a glowing liquid up to `level` (0 to 1, by the UV).

uniform vec3 liquid : source_color = vec3(0.36, 0.86, 0.60);
uniform float level : hint_range(0.0, 1.0) = 1.0;
uniform float glow = 0.0;

varying float high;
varying float round_way;

void vertex() {
	high = VERTEX.y / 2.5 + 0.5;
	round_way = atan(VERTEX.x, VERTEX.z);
}

void fragment() {
	float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float rim = step(0.80, edge);
	float shine = step(abs(round_way + 0.62), 0.07) + step(abs(round_way + 0.42), 0.025);
	float top = level + sin(round_way * 5.0 + TIME * 2.0) * 0.006;
	float wet = step(high, top) * step(0.002, level);
	float line = wet * step(top - 0.014, high);
	vec3 dry = vec3(0.80, 0.92, 0.90);
	ALBEDO = mix(dry, liquid * (1.0 + glow * 1.5), wet);
	ALBEDO = mix(ALBEDO, vec3(1.0), clamp(shine * 0.7 + line * 0.6 + glow * 0.5 * wet, 0.0, 1.0));
	ALPHA = clamp(mix(0.05, 0.36 + glow * 0.6, wet) + rim * 0.28 + shine * 0.35 + line * 0.4, 0.0, 1.0);
}
