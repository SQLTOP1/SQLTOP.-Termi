shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

uniform sampler2D foliage_tex : source_color, filter_nearest, repeat_disable;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway_mask = clamp(1.0 - UV.y, 0.0, 1.0);
	float gust = sin(TIME * 2.2 + wp.x * 0.7 + wp.z * 0.5) * 0.09;
	VERTEX.x += gust * sway_mask;
	VERTEX.z += gust * 0.55 * sway_mask;
}

void fragment() {
	vec4 tex = texture(foliage_tex, UV);
	if (tex.a < 0.45) {
		discard;
	}
	ALBEDO = tex.rgb * COLOR.rgb;
	// Emisión suave para setas luminosas y cristales (identificados por canal azul alto)
	float glow = step(0.68, tex.b) * step(0.55, tex.g);
	EMISSION = tex.rgb * glow * 0.45;
	ROUGHNESS = 0.88;
	SPECULAR = 0.05;
}
