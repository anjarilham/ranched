shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform vec4 albedo_color : source_color = vec4(0.45, 0.56, 0.28, 1.0);
uniform vec4 shadow_tint : source_color = vec4(0.24, 0.27, 0.25, 1.0);
uniform vec4 rim_color : source_color = vec4(0.92, 0.88, 0.74, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.16;
uniform float grain_strength : hint_range(0.0, 0.35) = 0.07;
uniform float crosshatch_strength : hint_range(0.0, 0.5) = 0.24;
uniform float emission_strength : hint_range(0.0, 4.0) = 0.0;
uniform vec4 emission_color : source_color = vec4(1.0, 0.55, 0.15, 1.0);

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float smooth_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Organic layered painterly variation (no blocky pixels).
	float n1 = smooth_noise(v_world_pos.xz * 0.42 + v_world_pos.y * 0.5);
	float n2 = smooth_noise(v_world_pos.xz * 1.45 - v_world_pos.y * 0.8);
	float organic = ((n1 * 0.65 + n2 * 0.35) - 0.5) * 2.0 * grain_strength;
	vec3 base = clamp(albedo_color.rgb + vec3(organic * 0.72, organic * 0.68, organic * 0.55), 0.0, 1.0);
	ALBEDO = base;
	ROUGHNESS = 0.90;
	METALLIC = 0.0;
	if (emission_strength > 0.001) {
		EMISSION = emission_color.rgb * emission_strength;
	}
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = ndl * ATTENUATION;

	// Crisp 3-band cel shading (Borderlands-inspired stepped light + shadow crosshatch).
	float band = 0.0;
	if (lit > 0.54) {
		band = 0.96;
	} else if (lit > 0.14) {
		band = 0.76;
	} else {
		band = 0.46;
	}

	// Subtle comic crosshatching inside shadow bands.
	float hatch_mask = step(lit, 0.14);
	vec2 screen_p = FRAGCOORD.xy;
	float diag_a = step(0.86, fract((screen_p.x + screen_p.y) * 0.18));
	float diag_b = step(0.90, fract((screen_p.x - screen_p.y) * 0.15));
	float hatch = clamp(diag_a + diag_b * 0.5, 0.0, 1.0) * hatch_mask * crosshatch_strength;

	vec3 shadow_col = ALBEDO * shadow_tint.rgb * 1.35;
	vec3 lit_col = mix(shadow_col, ALBEDO * LIGHT_COLOR * band, step(0.14, lit));
	lit_col *= (1.0 - hatch);

	// Crisp rim highlight on sunlit silhouette edges.
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(0.68, 0.78, 1.0 - ndv) * step(0.14, lit) * rim_strength;
	DIFFUSE_LIGHT += (lit_col + rim_color.rgb * rim) * 0.72;
}
