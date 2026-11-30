shader_type spatial;
render_mode cull_disabled, specular_disabled;
// WP-03C · Folhagem compartilhada (copas, pinheiros, arbustos, samambaias, capim). Um material por modelo.
// A cor de cada instância vem do hash da posição do MultiMesh: mesma paleta para a malha inteira,
// com matizes de verde variados e manchas outonais (amarelo/laranja) agrupadas pelo mesmo campo do terreno.

#include "res://assets/environment/serra/shaders/see_through.gdshaderinc"

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_alpha = true;
uniform float tex_mean = 1.0;
uniform float detail = 0.0;        // 0 = cor chapada; 1 = luminância da textura
uniform float grad = 0.0;          // usa a cor de vértice como gradiente base -> ponta
uniform float base_dark = 0.55;
uniform float autumn = 0.5;        // fração máxima de plantas outonais
uniform float autumn_force = 0.0;  // copas douradas dos marcos, independentemente do campo
uniform float wind = 0.012;
uniform float mesh_height = 4.0;
uniform vec3 green_a : source_color = vec3(0.30, 0.52, 0.19);
uniform vec3 green_b : source_color = vec3(0.42, 0.60, 0.21);
uniform vec3 green_c : source_color = vec3(0.52, 0.60, 0.20);
uniform vec3 fall_a : source_color = vec3(0.92, 0.76, 0.24);
uniform vec3 fall_b : source_color = vec3(0.93, 0.52, 0.16);
uniform vec3 fall_c : source_color = vec3(0.82, 0.30, 0.12);

varying vec3 v_pick;
varying float v_field;
varying float v_h;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	v_pick = vec3(hash12(origin.xz), hash12(origin.xz + 17.3), hash12(origin.xz * 1.7 + 91.1));
	// Mesmo campo "field" do shader do terreno: copas outonais e pasto dourado coincidem.
	v_field = 0.5 + 0.5 * sin(origin.x / 83.0 + 1.7) * cos(origin.z / 71.0 - 0.6);
	float hh = clamp(VERTEX.y / mesh_height, 0.0, 1.5);
	v_h = hh;
	float ph = TIME * 1.2 + origin.x * 0.17 + origin.z * 0.23;
	VERTEX.x += sin(ph + VERTEX.y * 0.7) * wind * hh * hh * mesh_height;
	VERTEX.z += cos(ph * 0.83 + VERTEX.y * 0.5) * wind * 0.6 * hh * hh * mesh_height;
}

void fragment() {
	if (see_through_hidden(VERTEX, VIEW_MATRIX, PROJECTION_MATRIX, FRAGCOORD.xy)) {
		discard;
	}
	vec4 t = texture(tex, UV);
	if (use_alpha) {
		ALPHA = t.a;
		ALPHA_SCISSOR_THRESHOLD = 0.2;
	}
	vec3 green = mix(mix(green_a, green_b, v_pick.x), green_c, v_pick.y * 0.7);
	vec3 fall = mix(mix(fall_a, fall_b, v_pick.y), fall_c, smoothstep(0.55, 1.0, v_pick.z) * 0.7);
	float a = max(autumn_force, autumn * smoothstep(0.64, 0.86, v_field + (v_pick.z - 0.5) * 0.3));
	vec3 base = mix(green, fall, a);
	float lum = dot(t.rgb, vec3(0.299, 0.587, 0.114)) / max(tex_mean, 0.01);
	float shade = mix(1.0, clamp(lum, 0.4, 1.6), detail);
	float gradient = mix(1.0, mix(base_dark, 1.0, smoothstep(0.0, 1.0, COLOR.r)), grad);
	float top = mix(0.86, 1.08, clamp(v_h, 0.0, 1.0));
	ALBEDO = base * shade * gradient * top;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
