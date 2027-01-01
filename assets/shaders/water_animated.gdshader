shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;

uniform vec3 shallow_color : source_color = vec3(0.18, 0.64, 0.72);
uniform vec3 deep_color : source_color = vec3(0.08, 0.32, 0.50);
uniform vec3 sky_reflect : source_color = vec3(0.62, 0.84, 0.96);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = sin(wpos.x * 1.45 + TIME * 2.2) * 0.055 + cos(wpos.z * 1.75 + TIME * 1.8) * 0.045;
	VERTEX.y += wave;
}

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	float shimmer = sin(wpos.x * 3.1 + TIME * 2.7) * cos(wpos.z * 3.1 - TIME * 2.1) * 0.07;
	vec3 base_col = mix(deep_color, shallow_color, clamp(0.42 + shimmer, 0.0, 1.0));
	ALBEDO = mix(base_col, sky_reflect, clamp(fresnel * 0.65, 0.0, 0.75));
	ALPHA = 0.74;
	ROUGHNESS = 0.14;
	SPECULAR = 0.72;
}
