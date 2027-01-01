shader_type spatial;
render_mode cull_back, depth_draw_opaque, ambient_light_disabled;
// Painted valley floor: grass brush strokes, trodden paths, bare training
// earth and muddy stream banks. Shapes come from ranch_layout.gd.

uniform vec2 stream_pts[64];
uniform int stream_count = 0;
uniform vec4 path_seg[48];
uniform float path_width[48];
uniform int path_count = 0;
uniform vec4 dirt_patch[16]; // centre x, centre z, radius x, radius z
uniform int dirt_count = 0;
uniform float scramble = 0.0; // 1 breaks up the repeat in large patches of noise
uniform vec3 ambient_tint : source_color = vec3(0.62, 0.66, 0.70);

varying vec3 v_world;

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

float seg_dist(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

// One short painted stroke per cell, leaning at a random angle.
float strokes(vec2 p, float density, out float tone) {
	vec2 g = p * density;
	vec2 id = floor(g);
	float best = 0.0;
	tone = 0.5;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 c = id + vec2(float(x), float(y));
			vec2 centre = c + vec2(hash21(c), hash21(c + 7.7));
			float ang = (hash21(c + 3.3) - 0.5) * 1.8 + 1.57;
			vec2 d = mat2(vec2(cos(ang), -sin(ang)), vec2(sin(ang), cos(ang))) * (g - centre);
			float s = 1.0 - smoothstep(0.7, 1.0, length(d * vec2(1.6, 5.5)));
			if (s > best) {
				best = s;
				tone = hash21(c + 11.0);
			}
		}
	}
	return best;
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world.xz;
	float wob = (noise(p * 0.9) - 0.5) * 0.7 + (noise(p * 2.7) - 0.5) * 0.3;
	float big = noise(p * 0.13) * 0.6 + noise(p * 0.37 + 5.0) * 0.4;
	float mid = noise(p * 1.1);

	vec3 grass = mix(vec3(0.44, 0.48, 0.26), vec3(0.56, 0.58, 0.32), smoothstep(0.28, 0.72, big));
	grass = mix(grass, vec3(0.64, 0.61, 0.33), smoothstep(0.66, 0.84, noise(p * 0.22 + 20.0)) * 0.7);
	grass *= 0.95 + mid * 0.10;
	float tone;
	float s = strokes(p, 2.6, tone);
	grass = mix(grass, tone > 0.5 ? grass * 1.14 : grass * 0.83, s * 0.6);

	// Trodden earth: distance to the nearest path or bare patch.
	float dirt = 10.0;
	for (int i = 0; i < path_count; i++) {
		dirt = min(dirt, seg_dist(p, path_seg[i].xy, path_seg[i].zw) - path_width[i] * 0.5);
	}
	for (int i = 0; i < dirt_count; i++) {
		vec2 r = dirt_patch[i].zw;
		dirt = min(dirt, (length((p - dirt_patch[i].xy) / r) - 1.0) * min(r.x, r.y));
	}
	dirt += wob;
	vec3 earth = mix(vec3(0.69, 0.55, 0.36), vec3(0.80, 0.66, 0.45), smoothstep(0.25, 0.75, noise(p * 0.55 + 9.0)));
	earth *= 0.94 + noise(p * 3.5) * 0.12;
	float pebble_tone;
	float pebble = strokes(p + 31.0, 1.7, pebble_tone) * step(0.72, pebble_tone);
	earth = mix(earth, earth * 0.74, pebble * 0.7);
	// A worn fringe where grass gives way to soil.
	vec3 col = mix(grass, vec3(0.52, 0.49, 0.27), (1.0 - smoothstep(0.0, 0.55, dirt)) * 0.75);
	col = mix(col, earth, 1.0 - smoothstep(-0.18, 0.12, dirt));

	float water = 100.0;
	for (int i = 0; i < stream_count - 1; i++) {
		water = min(water, seg_dist(p, stream_pts[i], stream_pts[i + 1]));
	}
	water += wob * 0.55;
	col = mix(col, vec3(0.40, 0.42, 0.20), 1.0 - smoothstep(1.35, 2.1, water));
	col = mix(col, vec3(0.42, 0.33, 0.21) * (0.9 + noise(p * 4.0) * 0.25), 1.0 - smoothstep(1.28, 1.48, water));
	col = mix(col, vec3(0.20, 0.18, 0.13), 1.0 - smoothstep(1.06, 1.20, water));

	vec3 linear_col = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ALBEDO = linear_col;
	EMISSION = linear_col * pow(ambient_tint, vec3(2.2)) * 0.95;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float lit = max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += smoothstep(0.06, 0.34, lit) * (0.86 + 0.14 * lit) * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += smoothstep(0.0, 0.9, lit) * 0.30 * LIGHT_COLOR / PI;
	}
}
