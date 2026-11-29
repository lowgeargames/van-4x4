shader_type spatial;
// WP-03C · Serra distante (malha "Horizon"): facetas de baixo polígono, manchas de mata e rocha e
// bruma azulada. A cor perto do perímetro acompanha a paleta do terreno.

uniform vec3 c_low : source_color = vec3(0.27, 0.37, 0.19);
uniform vec3 c_wood : source_color = vec3(0.17, 0.27, 0.18);
uniform vec3 c_mid : source_color = vec3(0.45, 0.43, 0.34);
uniform vec3 c_high : source_color = vec3(0.50, 0.49, 0.49);
uniform vec3 c_haze : source_color = vec3(0.47, 0.57, 0.74);
uniform sampler2D tex_noise : filter_linear_mipmap, repeat_enable;

varying vec3 v_wpos;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float h = v_wpos.y;
	float dist = length(v_wpos.xz);
	float n_macro = texture(tex_noise, v_wpos.xz / 520.0).r - 0.5;
	float n_meso = texture(tex_noise, v_wpos.zx / 140.0 + vec2(0.21, 0.63)).r - 0.5;
	vec3 col = mix(c_low, c_mid, smoothstep(85.0, 165.0, h + n_macro * 60.0));
	col = mix(col, c_wood, smoothstep(-0.15, 0.4, n_meso) * 0.55 * (1.0 - smoothstep(120.0, 180.0, h)));
	col = mix(col, c_high, smoothstep(165.0, 250.0, h + n_meso * 50.0));
	col *= 1.0 + n_macro * 0.2;
	// Longe, a bruma lilás-azulada separa as cristas.
	col = mix(col, c_haze, smoothstep(520.0, 1000.0, dist) * 0.65);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
