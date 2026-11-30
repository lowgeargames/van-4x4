shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// WP-04B · Espuma deitada na água: anel quebrado com bolhas, usado no impacto e na esteira.

varying float v_seed;

void vertex() {
	v_seed = INSTANCE_CUSTOM.x;
	// Sempre horizontal, qualquer que seja a rotação da partícula.
	float size = length(MODEL_MATRIX[0].xyz);
	float c = cos(v_seed) * size;
	float s = sin(v_seed) * size;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(c, 0.0, -s, 0.0), vec4(0.0, size, 0.0, 0.0), vec4(s, 0.0, c, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float angle = atan(p.y, p.x);
	float edge = 0.86 + 0.09 * sin(angle * 4.0 + v_seed * 5.0) + 0.05 * sin(angle * 9.0 - v_seed * 11.0);
	float ring = smoothstep(edge - 0.34, edge - 0.18, r) * (1.0 - smoothstep(edge - 0.08, edge, r));
	float gaps = step(-0.35, sin(angle * 7.0 + v_seed * 3.0) + sin(angle * 3.0 - v_seed));
	vec2 cell = fract(p * 3.3 + v_seed) - 0.5;
	float bubbles = (1.0 - smoothstep(0.12, 0.22, length(cell))) * step(r, edge - 0.3) * step(0.25, r);
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * clamp(ring * gaps + bubbles * 0.55, 0.0, 1.0);
}
