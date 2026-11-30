shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// WP-04B · Fragmentos opacos (torrões, pedrisco, capim, gotas, lascas, folhas): cor por partícula
// com um sombreado de duas faces, sem transparência para não somar sobreposição.

uniform vec3 sun_dir = vec3(-0.567, 0.53, 0.63);
// Brilho na face sem sol: baixo para terra e madeira, alto para água e faíscas.
uniform float shade_floor : hint_range(0.0, 1.2) = 0.68;
// Pedaços que voam para cima da lente encolhem, em vez de virar placas gigantes na tela.
uniform vec2 near_shrink = vec2(2.0, 5.5);

void vertex() {
	VERTEX *= smoothstep(near_shrink.x, near_shrink.y, distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD));
}

void fragment() {
	vec3 sun = normalize((VIEW_MATRIX * vec4(sun_dir, 0.0)).xyz);
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	ALBEDO = COLOR.rgb * (shade_floor + (1.1 - shade_floor) * max(dot(n, sun), 0.0));
}
