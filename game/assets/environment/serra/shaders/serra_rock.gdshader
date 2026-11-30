shader_type spatial;
render_mode specular_disabled;
// WP-03C · Rochas. Textura do pack dessaturada para cinza quente, musgo nas faces voltadas para cima
// (em parte das rochas) e poeira de terra na base, para assentar a pedra no chão.

#include "res://assets/environment/serra/shaders/see_through.gdshaderinc"

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.88, 0.86, 0.80);
uniform vec3 moss : source_color = vec3(0.34, 0.46, 0.19);
uniform vec3 soil : source_color = vec3(0.44, 0.33, 0.20);
uniform float mesh_min_y = 0.0;
uniform float mesh_height = 1.0;

varying vec3 v_wn;
varying float v_pick;
varying float v_base;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	v_wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	vec3 origin = MODEL_MATRIX[3].xyz;
	v_pick = hash12(origin.xz);
	v_base = 1.0 - smoothstep(0.0, 0.22, (VERTEX.y - mesh_min_y) / max(mesh_height, 0.01));
}

void fragment() {
	if (see_through_hidden(VERTEX, VIEW_MATRIX, PROJECTION_MATRIX, FRAGCOORD.xy)) {
		discard;
	}
	vec3 t = texture(tex, UV).rgb;
	float lum = dot(t, vec3(0.299, 0.587, 0.114));
	vec3 col = mix(t, vec3(lum), 0.6) * tint * 1.3;
	float top = smoothstep(0.55, 0.85, normalize(v_wn).y) * step(0.35, v_pick) * (0.55 + 0.45 * v_pick);
	col = mix(col, moss * (0.7 + 0.8 * lum), top * 0.8);
	col = mix(col, soil, v_base * 0.55);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
