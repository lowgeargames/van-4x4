// WP-04C · Janela de visão: o que fica entre a câmera e a van (copas, troncos, pedras) se dissolve
// em pontilhado. O serra_art informa onde a van está; com força zero nada muda.

uniform vec4 see_focus = vec4(0.0); // xyz = van no mundo, w = força
uniform float see_radius = 0.26;    // tamanho da janela, em tangente do ângulo de visão

// Verdadeiro quando o fragmento deve ser descartado.
bool see_through_hidden(vec3 view_vertex, mat4 view_matrix, mat4 projection, vec2 frag_coord) {
	// Projeção ortográfica é o passe de sombra do sol: as sombras ficam inteiras.
	if (see_focus.w <= 0.0 || projection[3][3] != 0.0) {
		return false;
	}
	vec3 focus = (view_matrix * vec4(see_focus.xyz, 1.0)).xyz;
	float focus_depth = -focus.z;
	float depth = -view_vertex.z;
	if (focus_depth <= 0.5 || depth <= 0.0) {
		return false;
	}
	// Só o que está claramente à frente da van.
	float front = 1.0 - smoothstep(focus_depth - 2.6, focus_depth - 1.2, depth);
	vec2 apart = view_vertex.xy / depth - focus.xy / focus_depth;
	float hole = 1.0 - smoothstep(see_radius * 0.65, see_radius, length(apart * vec2(0.8, 1.0)));
	// Folhas coladas à lente somem em qualquer ponto da tela.
	hole = max(hole, 1.0 - smoothstep(1.5, 4.5, depth));
	float noise = fract(52.9829189 * fract(dot(frag_coord, vec2(0.06711056, 0.00583715))));
	return hole * front * see_focus.w * 0.93 > noise;
}
