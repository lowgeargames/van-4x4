shader_type spatial;
render_mode specular_disabled;
// WP-03C · Troncos. Textura do pack, tom mais quente e mesmo balanço do shader de folhagem
// (mesma fórmula e mesmos parâmetros wind/mesh_height, para a copa não se soltar do tronco).

#include "res://assets/environment/serra/shaders/see_through.gdshaderinc"

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0, 0.92, 0.80);
uniform float wind = 0.012;
uniform float mesh_height = 6.0;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float hh = clamp(VERTEX.y / mesh_height, 0.0, 1.5);
	float ph = TIME * 1.2 + origin.x * 0.17 + origin.z * 0.23;
	VERTEX.x += sin(ph + VERTEX.y * 0.7) * wind * hh * hh * mesh_height;
	VERTEX.z += cos(ph * 0.83 + VERTEX.y * 0.5) * wind * 0.6 * hh * hh * mesh_height;
}

void fragment() {
	if (see_through_hidden(VERTEX, VIEW_MATRIX, PROJECTION_MATRIX, FRAGCOORD.xy)) {
		discard;
	}
	vec3 t = texture(tex, UV).rgb;
	ALBEDO = t * tint * COLOR.rgb * 1.1;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
