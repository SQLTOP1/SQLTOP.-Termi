shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;

uniform sampler2D atlas_tex : source_color, filter_nearest, repeat_disable;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 tex = texture(atlas_tex, UV);
	if (tex.a < 0.45) {
		discard;
	}
	// Variación sutil orgánica por posición mundial para romper repetición visual
	float micro = sin(floor(world_pos.x) * 12.9898 + floor(world_pos.z) * 78.233) * 43758.5453;
	float tone = 0.96 + fract(micro) * 0.08;
	ALBEDO = tex.rgb * COLOR.rgb * tone;
	ROUGHNESS = 0.88;
	SPECULAR = 0.12;
}
