shader_type spatial;
render_mode specular_disabled;
// WP-03D · Material único das instalações. Os modelos Kenney são repintados sobre o colormap, como
// na oficina, com a paleta de cada local; as estruturas geradas (torre, cercas, tubos, placas) usam
// a cor por vértice. Um só shader: as variações são parâmetros e não compilam programas novos.

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_texture = true;
uniform vec3 plaster : source_color = vec3(0.67, 0.60, 0.49);
uniform vec3 roof : source_color = vec3(0.52, 0.27, 0.19);
uniform vec3 dust : source_color = vec3(0.47, 0.33, 0.22);

// UV2.x: altura acima da base da peça, em metros. UV2.y: brilho próprio (luz de sinalização).
varying float v_height;
varying float v_glow;

void vertex() {
	v_height = UV2.x;
	v_glow = UV2.y;
}

void fragment() {
	vec3 col;
	if (use_texture) {
		vec3 c = texture(tex, UV).rgb;
		float lum = dot(c, vec3(0.299, 0.587, 0.114));
		float high = max(c.r, max(c.g, c.b));
		float sat = high > 0.0 ? (high - min(c.r, min(c.g, c.b))) / high : 0.0;
		float white = smoothstep(0.45, 0.7, lum) * (1.0 - smoothstep(0.3, 0.5, sat));
		col = mix(c * 0.74, plaster * (0.55 + 0.45 * lum), white);
		float sage = smoothstep(0.0, 0.03, c.g - c.r) * step(c.b, c.g) * (1.0 - smoothstep(0.7, 0.85, sat)) * (1.0 - white);
		col = mix(col, roof * (0.45 + 1.5 * lum), sage);
	} else {
		col = COLOR.rgb;
	}
	col = mix(col, col * dust * 1.9, (1.0 - smoothstep(0.0, 1.3, v_height)) * 0.5);
	ALBEDO = col;
	EMISSION = col * v_glow;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
