shader_type spatial;
// WP-03C · Serra distante (malha "Horizon"): facetas de baixo polígono, estratos e bruma azulada.

uniform vec3 c_low : source_color = vec3(0.30, 0.44, 0.20);
uniform vec3 c_mid : source_color = vec3(0.47, 0.47, 0.44);
uniform vec3 c_high : source_color = vec3(0.64, 0.61, 0.62);
uniform vec3 c_haze : source_color = vec3(0.52, 0.60, 0.78);

varying vec3 v_wpos;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float h = v_wpos.y;
	float dist = length(v_wpos.xz);
	vec3 col = mix(c_low, c_mid, smoothstep(70.0, 160.0, h));
	col = mix(col, c_high, smoothstep(170.0, 260.0, h));
	float strata = 0.5 + 0.5 * sin(h * 0.33 + sin(v_wpos.x * 0.017) * 2.2 + sin(v_wpos.z * 0.013) * 1.6);
	col *= 0.90 + 0.18 * strata;
	// Perto do perímetro jogável a malha usa o verde do terreno; longe, a bruma lilás-azulada.
	col = mix(col, c_haze, smoothstep(520.0, 1050.0, dist) * 0.4);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
}
