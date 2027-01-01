shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, ambient_light_disabled;
// Grass tufts and flower heads: flat colour per instance, lit like the ground.

uniform vec3 ambient_tint : source_color = vec3(0.62, 0.66, 0.70);

void fragment() {
	vec3 linear_col = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2));
	ALBEDO = linear_col;
	EMISSION = linear_col * pow(ambient_tint, vec3(2.2)) * 0.95;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float lit = max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += smoothstep(0.06, 0.34, lit) * (0.86 + 0.14 * lit) * LIGHT_COLOR / PI;
	}
}
