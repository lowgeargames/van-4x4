shader_type spatial;
render_mode specular_disabled;
// WP-03C.1 · Modelos Kenney da oficina com cara de instalação de campo, sobre o mesmo colormap:
// paredes brancas viram reboco creme, telhados e estruturas sálvia viram chapa enferrujada,
// cores de segurança ficam mais foscas e a base das peças ganha poeira de terra.

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 plaster : source_color = vec3(0.67, 0.60, 0.49);
uniform vec3 roof : source_color = vec3(0.52, 0.27, 0.19);
uniform vec3 dust : source_color = vec3(0.47, 0.33, 0.22);

varying float v_height;

void vertex() {
	// Altura acima da base da peça, em metros.
	v_height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - MODEL_MATRIX[3].y;
}

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	float high = max(c.r, max(c.g, c.b));
	float sat = high > 0.0 ? (high - min(c.r, min(c.g, c.b))) / high : 0.0;
	// Brancos e cremes claros.
	float white = smoothstep(0.45, 0.7, lum) * (1.0 - smoothstep(0.3, 0.5, sat));
	vec3 col = mix(c * 0.74, plaster * (0.55 + 0.45 * lum), white);
	// Verde pouco saturado (telhados, molduras e torres); plantas, mais saturadas, ficam.
	float sage = smoothstep(0.0, 0.03, c.g - c.r) * step(c.b, c.g) * (1.0 - smoothstep(0.7, 0.85, sat)) * (1.0 - white);
	col = mix(col, roof * (0.45 + 1.5 * lum), sage);
	col = mix(col, col * dust * 1.9, (1.0 - smoothstep(0.0, 1.3, v_height)) * 0.5);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
