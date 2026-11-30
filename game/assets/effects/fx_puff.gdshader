shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// WP-04B · Nuvem estilizada: de frente para a câmera, polígono irregular por partícula com o miolo
// mais claro para dar volume. Serve a poeira, névoa de lama e água, fumaça e serragem.

// Partículas coladas à lente somem, para a poeira nunca tapar a tela.
uniform vec2 near_fade = vec2(2.5, 6.0);

const float SIDES = 11.0;

// Sobe a nuvem em frações do tamanho, para a base não ser cortada pelo chão.
uniform float ground_lift = 0.0;

varying float v_seed;

void vertex() {
	v_seed = INSTANCE_CUSTOM.x;
	float size = length(MODEL_MATRIX[0].xyz);
	vec4 origin = MODEL_MATRIX[3] + vec4(0.0, size * ground_lift, 0.0, 0.0);
	mat4 facing = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), origin);
	facing *= mat4(
		vec4(cos(v_seed), -sin(v_seed), 0.0, 0.0), vec4(sin(v_seed), cos(v_seed), 0.0, 0.0),
		vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * facing * mat4(
		vec4(size, 0.0, 0.0, 0.0), vec4(0.0, size, 0.0, 0.0), vec4(0.0, 0.0, size, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

float corner(float index) {
	return 0.58 + 0.40 * fract(sin((mod(index, SIDES) + 1.0) * 91.7 + v_seed * 41.3) * 4753.5);
}

void fragment() {
	// Polígono irregular de arestas retas, em facetas: uma pedra de fumaça low-poly, não uma bolinha.
	vec2 p = UV * 2.0 - 1.0;
	float turn = (atan(p.y, p.x) / TAU + 0.5) * SIDES;
	float index = floor(turn);
	float step_angle = TAU / SIDES;
	float inside = fract(turn) * step_angle;
	float r0 = corner(index);
	float r1 = corner(index + 1.0);
	float edge = r0 * r1 * sin(step_angle) / (r0 * sin(inside) + r1 * sin(step_angle - inside));
	float radius = length(p) / edge;
	float body = 1.0 - smoothstep(0.76, 1.0, radius);
	// A base esmaece: a nuvem assenta no chão sem linha de corte.
	body *= 1.0 - smoothstep(0.30, 0.85, p.y) * step(0.01, ground_lift);
	// Faces voltadas para cima e para a esquerda mais claras; o miolo é uma faceta à parte.
	float facing = cos((index + 0.5) * step_angle - PI - 4.1);
	float shade = radius < 0.46 ? 1.03 : 0.97 + 0.07 * facing;
	ALBEDO = COLOR.rgb * shade;
	ALPHA = COLOR.a * body * smoothstep(near_fade.x, near_fade.y, length(VERTEX));
}
