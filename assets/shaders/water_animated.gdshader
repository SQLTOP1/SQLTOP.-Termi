shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;

uniform vec3 shallow_color : source_color = vec3(0.18, 0.66, 0.68);
uniform vec3 deep_color : source_color = vec3(0.08, 0.34, 0.48);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = sin(wpos.x * 1.4 + TIME * 2.1) * 0.055 + cos(wpos.z * 1.7 + TIME * 1.8) * 0.045;
	VERTEX.y += wave;
}

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float shimmer = sin(wpos.x * 3.0 + TIME * 2.6) * cos(wpos.z * 3.0 - TIME * 2.2) * 0.06;
	ALBEDO = mix(deep_color, shallow_color, clamp(fresnel * 0.75 + 0.35 + shimmer, 0.0, 1.0));
	ALPHA = 0.76;
	ROUGHNESS = 0.16;
	SPECULAR = 0.65;
}
