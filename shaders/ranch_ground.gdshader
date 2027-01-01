shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform vec4 grass_main : source_color = vec4(0.32, 0.41, 0.21, 1.0);
uniform vec4 grass_dark : source_color = vec4(0.21, 0.29, 0.15, 1.0);
uniform vec4 grass_dry : source_color = vec4(0.42, 0.44, 0.24, 1.0);
uniform vec4 dirt_road : source_color = vec4(0.60, 0.51, 0.36, 1.0);
uniform vec4 dirt_edge : source_color = vec4(0.43, 0.36, 0.24, 1.0);
uniform vec4 river_bank : source_color = vec4(0.34, 0.31, 0.24, 1.0);
uniform vec4 shadow_tint : source_color = vec4(0.17, 0.21, 0.21, 1.0);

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
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	v += snoise(p * 0.11) * 0.50;
	v += snoise(p * 0.31 + vec2(7.3, 2.1)) * 0.30;
	v += snoise(p * 0.92 + vec2(1.7, 9.4)) * 0.20;
	return v;
}

float sd_segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

float stream_center_x(float z) {
	return -0.6 + z * 0.25 + sin(z * 0.16) * 1.45;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world_pos.xz;
	float n = fbm(p);
	float fine = snoise(p * 2.4);
	float wobble = (snoise(p * 0.22) - 0.5) * 1.25;

	// Base painterly meadow grass (muted mossy olive + darker shadows + warm ochre highlights).
	vec3 col = mix(grass_dark.rgb, grass_main.rgb, smoothstep(0.24, 0.62, n));
	col = mix(col, grass_dry.rgb, smoothstep(0.62, 0.86, n) * 0.62);
	col += (fine - 0.5) * 0.055;

	// Subtle distant forest-edge darkening so the central ranch reads warmly.
	float edge_dark = smoothstep(22.0, 44.0, length(p * vec2(0.82, 1.0)));
	col = mix(col, grass_dark.rgb * 0.78, edge_dark * 0.55);

	// 1. Dirt roads leading into the ranch + interior paths (smooth analytic segments).
	float d_road = 999.0;
	// Southwest main wagon road entering from bottom-left into Grazing Meadow gate & bridge
	d_road = min(d_road, sd_segment(p, vec2(-42.0, 26.0), vec2(-22.0, 17.5)));
	d_road = min(d_road, sd_segment(p, vec2(-22.0, 17.5), vec2(-15.5, 11.5)));
	d_road = min(d_road, sd_segment(p, vec2(-15.5, 11.5), vec2(-12.2, 4.5)));
	d_road = min(d_road, sd_segment(p, vec2(-12.2, 4.5), vec2(-7.8, 0.2)));
	// Path from Rest Barn across Wooden Bridge into Training Grounds
	d_road = min(d_road, sd_segment(p, vec2(-8.2, -1.8), vec2(-3.2, 1.4)));
	d_road = min(d_road, sd_segment(p, vec2(-3.2, 1.4), vec2(4.2, 1.4)));
	d_road = min(d_road, sd_segment(p, vec2(4.2, 1.4), vec2(10.8, -0.5)));
	// Northeast country road winding down from the upper-right forest into the Training Grounds
	d_road = min(d_road, sd_segment(p, vec2(32.0, -26.0), vec2(21.5, -13.5)));
	d_road = min(d_road, sd_segment(p, vec2(21.5, -13.5), vec2(17.5, -6.5)));
	d_road = min(d_road, sd_segment(p, vec2(17.5, -6.5), vec2(11.5, -1.2)));
	// Southeast valley road leading out from the Training Grounds toward the bottom-right hills
	d_road = min(d_road, sd_segment(p, vec2(12.5, 6.2), vec2(20.5, 14.0)));
	d_road = min(d_road, sd_segment(p, vec2(20.5, 14.0), vec2(34.0, 24.5)));

	float road_edge = 1.0 - smoothstep(1.60, 2.75, d_road + wobble * 0.42);
	float road_core = 1.0 - smoothstep(0.95, 1.85, d_road + wobble * 0.32);

	// 2. Training Grounds cleared dirt plateau (organic ellipse on the right side).
	float d_train = length((p - vec2(11.5, -0.8)) * vec2(0.88, 1.08));
	float d_wits_pad = length((p - vec2(9.2, 6.2)) * vec2(0.95, 1.15));
	float train_mask = max(
		1.0 - smoothstep(8.2, 11.4, d_train + wobble * 1.1),
		1.0 - smoothstep(4.2, 6.4, d_wits_pad + wobble * 0.8)
	);

	// Barn courtyard worn dirt patch
	float barn_dirt = 1.0 - smoothstep(3.2, 5.4, length((p - vec2(-8.2, -2.6)) * vec2(0.82, 1.15)) + wobble * 0.6);

	float dirt_outer = clamp(max(road_edge, max(train_mask, barn_dirt)), 0.0, 1.0);
	float dirt_inner = clamp(max(road_core, max(train_mask * 0.85, barn_dirt * 0.8)), 0.0, 1.0);

	vec3 dirt_col = mix(dirt_edge.rgb, dirt_road.rgb, smoothstep(0.25, 0.78, n));
	dirt_col += (fine - 0.5) * 0.06;
	col = mix(col, dirt_edge.rgb * 0.94, dirt_outer * 0.75);
	col = mix(col, dirt_col, dirt_inner * 0.92);

	// Subtle wheel ruts along the outer entrance roads
	float rut = smoothstep(0.28, 0.58, abs(d_road - 0.65)) * road_core * step(13.0, length(p));
	col *= (1.0 - (1.0 - rut) * 0.08);

	// 3. Stream riverbed & muddy rocky banks
	float sx = stream_center_x(p.y);
	float d_stream = abs(p.x - sx);
	float bank_mask = 1.0 - smoothstep(1.4, 2.75, d_stream + wobble * 0.35);
	col = mix(col, river_bank.rgb * (0.85 + fine * 0.25), bank_mask);

	// Darkened wet edge right next to water
	float wet_edge = 1.0 - smoothstep(1.15, 1.65, d_stream + wobble * 0.2);
	col = mix(col, river_bank.rgb * 0.58, wet_edge);

	ALBEDO = col;
	ROUGHNESS = 0.95;
	METALLIC = 0.0;
}

void light() {
	float ndl = max(dot(NORMAL, LIGHT), 0.0);
	float lit = ndl * ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		float band = mix(0.56, 0.94, smoothstep(0.10, 0.38, lit));
		vec3 shadow_col = ALBEDO * shadow_tint.rgb * 1.55;
		vec3 lit_col = mix(shadow_col, ALBEDO * LIGHT_COLOR * band, smoothstep(0.08, 0.22, lit));
		// Subtle hand-inked crosshatch inside cast shadows on the ground
		float sh_mask = 1.0 - smoothstep(0.08, 0.24, lit);
		vec2 sp = FRAGCOORD.xy;
		float h = step(0.86, fract((sp.x + sp.y) * 0.17)) * sh_mask * 0.16;
		DIFFUSE_LIGHT += lit_col * (1.0 - h) * 0.72;
	} else {
		float soft_lit = smoothstep(0.0, 0.9, lit) * 0.36;
		DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * soft_lit;
	}
}
