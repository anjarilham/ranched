shader_type spatial;
render_mode cull_back, depth_draw_opaque, ambient_light_disabled;
// Creatures: soft two-tone paint with a little mottling, lit to match the ranch.

uniform vec4 albedo_color : source_color = vec4(0.35, 0.44, 0.24, 1.0);
uniform vec3 ambient_tint : source_color = vec3(0.62, 0.66, 0.70);
uniform float grain_strength : hint_range(0.0, 0.35) = 0.085;
uniform float emission_strength : hint_range(0.0, 4.0) = 0.0;
uniform vec4 emission_color : source_color = vec4(1.0, 0.58, 0.18, 1.0);

varying vec3 v_local;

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

void vertex() {
	v_local = VERTEX;
}

void fragment() {
	float mottle = noise(v_local.xz * 9.0 + v_local.y * 5.0) - 0.5;
	ALBEDO = clamp(albedo_color.rgb * (1.0 + mottle * grain_strength * 5.0), 0.0, 1.0);
	EMISSION = ALBEDO * pow(ambient_tint, vec3(2.2)) * 0.95 + emission_color.rgb * emission_strength;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float lit = max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += smoothstep(0.08, 0.36, lit) * (0.86 + 0.14 * lit) * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += smoothstep(0.0, 0.9, lit) * 0.35 * LIGHT_COLOR / PI;
	}
}
