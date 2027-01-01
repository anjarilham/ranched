shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform vec4 albedo_color : source_color = vec4(0.35, 0.44, 0.24, 1.0);
uniform vec4 shadow_tint : source_color = vec4(0.18, 0.21, 0.22, 1.0);
uniform vec4 rim_color : source_color = vec4(0.84, 0.80, 0.66, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.14;
uniform float grain_strength : hint_range(0.0, 0.35) = 0.085;
uniform float crosshatch_strength : hint_range(0.0, 0.6) = 0.28;
uniform float emission_strength : hint_range(0.0, 4.0) = 0.0;
uniform vec4 emission_color : source_color = vec4(1.0, 0.58, 0.18, 1.0);

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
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
	// Painterly multi-octave surface weathering.
	float n1 = smooth_noise(v_world_pos.xz * 0.55 + v_world_pos.y * 0.9);
	float n2 = smooth_noise(v_world_pos.xz * 2.1 - v_world_pos.y * 1.4);
	float n3 = smooth_noise(v_world_pos.xy * 4.2 + v_world_pos.z * 2.7);
	float organic = ((n1 * 0.52 + n2 * 0.33 + n3 * 0.15) - 0.5) * 2.0 * grain_strength;

	// Subtle ink-grit darkening along lower crevices.
	float grit = smoothstep(0.65, 0.95, n3) * 0.06;
	vec3 base = clamp(albedo_color.rgb + vec3(organic * 0.72, organic * 0.66, organic * 0.52) - vec3(grit), 0.0, 1.0);
	ALBEDO = base;
	ROUGHNESS = 0.92;
	METALLIC = 0.0;
	if (emission_strength > 0.001) {
		EMISSION = emission_color.rgb * emission_strength;
	}
}

void light() {
	float ndl = max(dot(NORMAL, LIGHT), 0.0);
	float lit = ndl * ATTENUATION;

	if (LIGHT_IS_DIRECTIONAL) {
		// Darker, moody 3-band Borderlands-inspired cel shading on sunlight.
		float band = 0.42;
		if (lit > 0.56) {
			band = 0.94;
		} else if (lit > 0.16) {
			band = 0.72;
		}

		// Subtle comic ink crosshatching in shadowed planes.
		float hatch_mask = step(lit, 0.18);
		vec2 sp = FRAGCOORD.xy;
		float diag_a = step(0.84, fract((sp.x + sp.y) * 0.19));
		float diag_b = step(0.89, fract((sp.x - sp.y) * 0.16));
		float hatch = clamp(diag_a + diag_b * 0.55, 0.0, 1.0) * hatch_mask * crosshatch_strength;

		vec3 shadow_col = ALBEDO * shadow_tint.rgb * 1.45;
		vec3 lit_col = mix(shadow_col, ALBEDO * LIGHT_COLOR * band, step(0.16, lit));
		lit_col *= (1.0 - hatch);

		float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float rim = smoothstep(0.70, 0.80, 1.0 - ndv) * step(0.16, lit) * rim_strength;
		DIFFUSE_LIGHT += (lit_col + rim_color.rgb * rim) * 0.70;
	} else {
		// Soft warm falloff for braziers and barn lantern (no harsh circular cel discs on the ground!).
		float soft_lit = smoothstep(0.0, 0.85, lit) * 0.42;
		DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * soft_lit;
	}
}
