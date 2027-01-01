shader_type spatial;
render_mode cull_back, depth_draw_opaque, ambient_light_disabled;
// Hand-painted surfaces for the merged ranch meshes. Vertex colour gives the
// base hue; "pattern" paints boards, shingles, straw or stone over it.

uniform int pattern = 0; // 0 plain, 1 wood, 2 planks, 3 shingle, 4 straw, 5 stone, 6 leaves, 7 glow, 8 mossy boards
uniform float mossy = 1.0; // how much moss grows on shingles
uniform float scramble = 0.0; // 1 breaks up the repeat in large patches of noise
uniform vec3 ambient_tint : source_color = vec3(0.62, 0.66, 0.70);

varying vec3 v_world;
varying vec3 v_color;

float hash21(vec2 p) {
	p = fract(p * (vec2(127.1, 311.7) + scramble * vec2(0.0537, 0.0219)));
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

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_color = COLOR.rgb;
}

void fragment() {
	vec3 col = v_color;
	vec2 uv = UV;
	float dab = noise(v_world.xz * 2.3 + v_world.y * 1.7) - 0.5;
	if (pattern == 1) {
		float grain = noise(vec2(uv.x * 16.0, uv.y * 1.6)) - 0.5;
		col *= 1.0 + grain * 0.34 + dab * 0.12;
	} else if (pattern == 2) {
		float board = floor(uv.x / 0.36);
		float edge = fract(uv.x / 0.36);
		float grain = noise(vec2(uv.x * 18.0, uv.y * 1.4 + board * 7.0)) - 0.5;
		col *= 0.86 + hash21(vec2(board, 3.1)) * 0.3 + grain * 0.28;
		col *= 1.0 - (1.0 - smoothstep(0.03, 0.11, edge)) * 0.45;
	} else if (pattern == 3) {
		float row = floor(uv.y / 0.46);
		float x = uv.x / 0.34 + hash21(vec2(row, 1.0));
		vec2 cell = vec2(floor(x), row);
		col *= 0.82 + hash21(cell) * 0.36 + dab * 0.14;
		col *= 1.0 - (1.0 - smoothstep(0.04, 0.16, fract(uv.y / 0.46))) * 0.45;
		col *= 1.0 - (1.0 - smoothstep(0.03, 0.12, fract(x))) * 0.28;
		float moss = noise(v_world.xz * 0.75) * 0.65 + noise(v_world.xz * 3.4 + v_world.y) * 0.35;
		col = mix(col, vec3(0.38, 0.42, 0.18) * (0.9 + dab * 0.4), smoothstep(0.56, 0.68, moss) * 0.85 * mossy);
	} else if (pattern == 4) {
		float a = noise(vec2(v_world.x * 15.0 + v_world.z * 7.0, v_world.z * 2.6 - v_world.y * 4.0));
		float b = noise(vec2(v_world.z * 14.0 - v_world.x * 9.0, v_world.x * 2.8 + v_world.y * 3.0));
		col *= 0.80 + max(a, b) * 0.38;
		col = mix(col, vec3(0.98, 0.86, 0.46), smoothstep(0.74, 0.92, max(a, b)) * 0.5);
	} else if (pattern == 5) {
		float blot = noise(uv * 3.1 + v_world.xz) - 0.5;
		float speck = step(0.80, noise(v_world.xz * 11.0 + v_world.y * 9.0));
		col *= 1.0 + blot * 0.22 + dab * 0.10 - speck * 0.08;
	} else if (pattern == 6) {
		float leaf = noise(v_world.xz * 5.5 + v_world.y * 4.0) - 0.5;
		col *= 1.0 + leaf * 0.34 + dab * 0.18;
	} else if (pattern == 8) {
		float grain = noise(vec2(uv.x * 16.0, uv.y * 1.6)) - 0.5;
		col *= 1.0 + grain * 0.34 + dab * 0.12;
		float moss = noise(v_world.xz * 1.1 + 4.0) * 0.6 + noise(v_world.xz * 4.0 + v_world.y) * 0.4;
		col = mix(col, vec3(0.38, 0.42, 0.18) * (0.9 + dab * 0.4), smoothstep(0.58, 0.70, moss) * 0.8);
	} else {
		col *= 1.0 + dab * 0.10;
	}
	col = clamp(col, 0.0, 1.0);
	vec3 linear_col = pow(col, vec3(2.2));
	if (pattern == 7) {
		ALBEDO = vec3(0.0);
		EMISSION = linear_col * (1.25 + sin(TIME * 7.0 + v_world.x * 3.0) * 0.15);
	} else {
		ALBEDO = linear_col;
		// Cool fill light, painted in directly so shade stays soft and readable.
		EMISSION = linear_col * pow(ambient_tint, vec3(2.2)) * 0.95;
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float lit = max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += smoothstep(0.06, 0.34, lit) * (0.86 + 0.14 * lit) * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += smoothstep(0.0, 0.9, lit) * 0.35 * LIGHT_COLOR / PI;
	}
}
