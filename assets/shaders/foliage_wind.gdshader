shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway_mask = clamp(UV.y, 0.0, 1.0);
	float gust = sin(TIME * 2.2 + wp.x * 0.7 + wp.z * 0.5) * 0.11;
	VERTEX.x += gust * sway_mask;
	VERTEX.z += gust * 0.55 * sway_mask;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.85;
}
