shader_type spatial;
render_mode cull_back, depth_draw_opaque, ambient_light_disabled;
// Sculpted creatures, drawn like an inked comic: painted colour, black in the
// creases, tapering pen strokes, and shadows with a hatched edge.
// What the mesh carries is listed at the top of sculpt.gd.

uniform vec3 ambient_tint : source_color = vec3(0.62, 0.66, 0.70);
uniform vec3 ink_color : source_color = vec3(0.07, 0.045, 0.05);

// 0 is worn and inked, 1 is clean and bright, for the cheerful creatures.
uniform float clean : hint_range(0.0, 1.0) = 0.0;
// A mixed creature wears another's colours: what each slot was, and what it becomes.
uniform float recolour : hint_range(0.0, 1.0) = 0.0;
uniform vec3 was[3];
uniform vec3 becomes[3];

varying vec3 v_rest;
varying float v_open;
varying vec4 v_kind;
varying float v_hatch;
varying vec3 v_slot;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// A pen stroke wherever the noise crosses its middle, as wide as `wide`.
float stroke(vec3 p, float wide) {
	float n = abs(noise(p) - 0.5);
	float soft = fwidth(n) + 0.001;
	// Too small to see: fade rather than flicker.
	return (1.0 - smoothstep(wide, wide + soft, n)) * (1.0 - smoothstep(0.10, 0.30, soft)) * step(0.001, wide);
}

// How close to the border between two pebbles of skin.
float pebbles(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float near = 9.0;
	float next = 9.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 g = vec3(float(x), float(y), float(z));
				vec3 c = i + g;
				vec3 o = vec3(hash(c), hash(c + 7.7), hash(c + 15.1));
				float d = length(g + o - f);
				if (d < near) {
					next = near;
					near = d;
				} else if (d < next) {
					next = d;
				}
			}
		}
	}
	return next - near;
}

// The same lighter or darker shade, but of another colour.
vec3 shade_of(vec3 c, vec3 from, vec3 to) {
	float here = dot(c, vec3(0.3, 0.59, 0.11));
	float base = dot(from, vec3(0.3, 0.59, 0.11));
	return here < base ? to * here / max(base, 0.01) : mix(to, vec3(1.0), (here - base) / max(1.0 - base, 0.01));
}

void vertex() {
	v_slot = CUSTOM2.xyz;
	v_rest = CUSTOM0.xyz;
	v_open = CUSTOM0.w;
	v_kind = CUSTOM1;
}

void fragment() {
	vec3 p = v_rest;
	// At the rim of a triangle these can run a little past their range, and a
	// power of a negative number is a white flare once the glow finds it.
	vec4 color = clamp(COLOR, 0.0, 1.0);
	if (recolour > 0.5) {
		vec3 w = clamp(v_slot, 0.0, 1.0);
		vec3 mixed = color.rgb * clamp(1.0 - w.x - w.y - w.z, 0.0, 1.0);
		for (int i = 0; i < 3; i++) {
			mixed += shade_of(color.rgb, was[i], becomes[i]) * w[i];
		}
		color.rgb = clamp(mixed, 0.0, 1.0);
	}
	float open = clamp(v_open, 0.0, 1.0);
	float hide = clamp(1.0 - v_kind.x - v_kind.y - v_kind.z, 0.0, 1.0);
	vec3 paint = pow(color.rgb, vec3(2.2));
	float blot = noise(p * 5.0) * 0.65 + noise(p * 13.0) * 0.35;

	// Washes of paint: patchy, warmer where worn, darker towards the creases.
	paint *= mix(0.72 + blot * 0.56, 0.95 + blot * 0.10, clean);
	paint = mix(paint, paint * vec3(1.35, 1.12, 0.80), smoothstep(0.55, 0.8, blot) * hide * 0.7 * (1.0 - clean));
	paint *= mix(mix(vec3(0.42, 0.30, 0.40), vec3(0.62, 0.46, 0.56), clean), vec3(1.0), smoothstep(mix(0.25, 0.15, clean), mix(0.80, 0.62, clean), open));
	// Worn, pale edges.
	float worn = smoothstep(0.35, 0.95, UV.x + (blot - 0.5) * 0.5) * (1.0 - clean * 0.7);
	paint = mix(paint, paint * 1.5 + 0.05, worn * (0.35 + 0.45 * clamp(v_kind.x, 0.0, 1.0)));

	// Ink. Wrinkles run round the legs, and round the trunk.
	float depth = 1.0 - open;
	float where = smoothstep(0.46, 0.66, noise(p * 3.7 + 4.0) + depth * 0.45);
	vec3 bend = p + (noise(p * 6.0) - 0.5) * 0.10;
	float round_leg = stroke(bend * vec3(5.0, 23.0, 5.0), 0.075 * where);
	float round_trunk = stroke(bend * vec3(5.0, 5.0, 17.0) + 9.0, 0.070 * where);
	float ink = mix(round_trunk, round_leg, clamp(v_kind.w, 0.0, 1.0)) * hide * (1.0 - clean);
	// Pebbled skin in patches.
	float patchy = smoothstep(0.50, 0.62, noise(p * 2.9 + 21.0)) * hide * (1.0 - clamp(UV.y, 0.0, 1.0)) * (1.0 - clean);
	if (patchy > 0.01) {
		float gap = pebbles(p * 19.0);
		float soft = fwidth(gap) + 0.02;
		paint *= 1.0 - 0.50 * patchy * (1.0 - smoothstep(0.05, 0.05 + soft + 0.05, gap)) * (1.0 - smoothstep(0.2, 0.6, soft));
	}
	// Fur: many short strokes that follow the body.
	if (UV.y * hide > 0.1 && clean < 0.5) {
		float hair = stroke(bend * vec3(30.0, 30.0, 9.0), 0.10 * smoothstep(0.44, 0.66, noise(p * 7.0 + 2.0)));
		paint *= 1.0 - 0.42 * hair * UV.y * hide;
		ink *= 1.0 - 0.45 * UV.y;
	}
	// Cracks across the plates, scratches along them, and rings round the horns.
	if (v_kind.x > 0.5 && clean < 0.5) {
		float crack = pebbles(p * 5.5 + (blot - 0.5) * 0.5);
		float wide = 0.055 * smoothstep(0.40, 0.66, noise(p * 6.0 + 8.0));
		ink = max(ink, (1.0 - smoothstep(wide, wide + fwidth(crack) + 0.01, crack)) * step(0.004, wide) * (1.0 - smoothstep(0.10, 0.35, fwidth(crack))));
		ink = max(ink, 0.7 * stroke(p * vec3(42.0, 30.0, 7.0), 0.09 * smoothstep(0.52, 0.70, noise(p * 9.0))));
	}
	if (v_kind.y > 0.5) {
		float ring = stroke(vec3(p.xy * 5.0, v_kind.w * 34.0), 0.11 * smoothstep(0.36, 0.62, noise(p * 8.0)));
		ink = max(ink, ring * 0.85);
	}
	// Solid black where the skin folds.
	float fold = mix(0.40, 0.16, clean) + (noise(p * 24.0) - 0.5) * 0.16;
	ink = max(ink, 1.0 - smoothstep(fold - 0.06, fold + 0.04, open));
	ink *= 1.0 - color.a;

	ALBEDO = mix(paint, ink_color * ink_color, clamp(ink, 0.0, 1.0) * 0.94);
	// Light caught along the top of the outline.
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float catching = smoothstep(0.35, 0.50, rim) * smoothstep(0.0, 0.5, dot(NORMAL, up));
	EMISSION = ALBEDO * pow(ambient_tint, vec3(2.2)) * mix(0.95, 1.45, clean);
	EMISSION += paint * catching * 0.55 * (1.0 - ink);
	EMISSION += paint * color.a * 1.7;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	// Pen lines that the shadow's edge breaks into.
	float pen = dot(p, vec3(46.0, 62.0, 46.0)) + noise(p * 9.0) * 3.0;
	float fine = 1.0 - smoothstep(1.0, 3.0, fwidth(pen));
	EMISSION = clamp(EMISSION, 0.0, 4.0);
	v_hatch = (abs(fract(pen * 0.5) - 0.5) * 2.0 - 0.5) * fine * mix(1.0, 0.45, clean);
}

void light() {
	float facing = max(dot(NORMAL, LIGHT), 0.0);
	float lit = facing * ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		float edge = lit + v_hatch * 0.20;
		float tone = smoothstep(0.17, 0.22, edge) * 0.58 + smoothstep(0.48, 0.56, lit + v_hatch * 0.10) * 0.44;
		// A hard shine on horn, plate and anything wet.
		float shine = pow(max(dot(NORMAL, normalize(LIGHT + VIEW + 0.0001)), 0.0), 40.0) * ATTENUATION;
		tone += smoothstep(0.45, 0.55, shine) * clamp(v_kind.y * 0.5 + v_kind.x * 0.35 + v_kind.z * 0.9 + mix(0.12, 0.30, clean), 0.0, 1.0);
		DIFFUSE_LIGHT += tone * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += smoothstep(0.0, 0.9, lit) * 0.35 * LIGHT_COLOR / PI;
	}
}
