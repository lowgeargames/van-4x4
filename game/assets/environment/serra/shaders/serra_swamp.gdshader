shader_type spatial;
// WP-12A · Terreno do pântano. A cor do vértice vem do gerador: R = lama, G = mato, B = umidade.
// Lama em três tons, trilhas com sulcos (máscara de distância), margens escuras e brilhantes e rocha nas
// encostas. Na emenda com a Serra (G alto) o capim repete a cor do terreno antigo.

uniform sampler2D tex_mud : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_grass : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_road : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_rock_face : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_noise : filter_linear_mipmap, repeat_enable;
// R = distância à trilha, de 0 a 12 m.
uniform sampler2D tex_trails : filter_linear, repeat_disable;
uniform vec4 trail_rect = vec4(-1100.0, -500.0, 600.0, 600.0);

uniform vec3 c_dark : source_color = vec3(0.165, 0.115, 0.07);
uniform vec3 c_mid : source_color = vec3(0.285, 0.19, 0.11);
uniform vec3 c_light : source_color = vec3(0.43, 0.315, 0.19);
uniform vec3 c_trail : source_color = vec3(0.36, 0.255, 0.15);
uniform vec3 c_scum : source_color = vec3(0.27, 0.245, 0.095);
uniform vec3 c_grass_a : source_color = vec3(0.31, 0.43, 0.19);
uniform vec3 c_grass_b : source_color = vec3(0.45, 0.52, 0.23);
uniform vec3 c_rock_shade : source_color = vec3(0.35, 0.33, 0.29);
uniform vec3 c_rock_face : source_color = vec3(0.50, 0.46, 0.39);

varying vec3 v_wpos;
varying vec3 v_wn;
varying vec3 v_paint;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	v_paint = COLOR.rgb;
}

vec3 ratio(sampler2D t, vec2 uv, float strength) {
	return mix(vec3(1.0), texture(t, uv).rgb * 2.0, strength);
}

void fragment() {
	vec2 uv = v_wpos.xz;
	vec3 wn = normalize(v_wn);
	float slope = 1.0 - clamp(wn.y, 0.0, 1.0);
	float n_macro = texture(tex_noise, uv / 190.0).r - 0.5;
	float n_meso = texture(tex_noise, uv.yx / 43.0 + vec2(0.37, 0.11)).r - 0.5;
	float n_fine = texture(tex_noise, uv / 11.0 + vec2(0.71, 0.53)).r - 0.5;
	float detail = 1.0 - 0.65 * smoothstep(45.0, 240.0, length(VERTEX));
	vec3 grain = ratio(tex_mud, uv * 0.19, detail);

	// Lama: manchas escuras, médias e claras.
	vec3 mud = mix(c_dark, c_mid, smoothstep(-0.22, 0.06, n_meso + n_macro * 0.6));
	mud = mix(mud, c_light, smoothstep(0.08, 0.3, n_fine * 0.7 + n_macro * 0.5));
	mud = mix(mud, c_scum, smoothstep(0.14, 0.3, texture(tex_noise, uv / 71.0 + vec2(0.1, 0.6)).r - 0.5 + n_fine * 0.2) * 0.7);
	mud *= grain;

	// Trilhas: faixa batida mais clara com dois sulcos escuros e irregulares.
	float far = texture(tex_trails, (uv - trail_rect.xy) / trail_rect.zw).r * 12.0 + n_fine * 0.8 + n_meso * 0.7;
	float track = 1.0 - smoothstep(2.6, 4.2, far);
	mud = mix(mud, c_trail * ratio(tex_road, uv * 0.2, detail), track * 0.75);
	float rut = (1.0 - smoothstep(0.18, 0.55, abs(far - 1.25))) * track;
	mud = mix(mud, c_dark * grain * 0.8, rut * 0.85);

	// Mato nas transições e no alto.
	float grass_w = smoothstep(0.28, 0.72, v_paint.g + n_fine * 0.55 + n_meso * 0.3);
	vec3 grass = mix(c_grass_a, c_grass_b, smoothstep(0.2, 0.8, 0.5 + n_meso + n_macro * 0.4)) * ratio(tex_grass, uv * 0.15, detail);
	// No alto, o mesmo capim seco e o chão pedregoso do terreno antigo, para a emenda sumir na montanha.
	grass = mix(grass, vec3(0.21, 0.19, 0.08), smoothstep(88.0, 150.0, v_wpos.y + n_macro * 44.0));
	grass = mix(grass, vec3(0.21, 0.18, 0.12), smoothstep(125.0, 190.0, v_wpos.y + n_macro * 36.0) * 0.65);
	vec3 col = mix(mud, grass, grass_w);

	// Encharcado: escurece e brilha perto da água e nos sulcos.
	float wet = clamp(smoothstep(0.35, 0.95, v_paint.b + n_fine * 0.45) + rut * 0.6, 0.0, 1.0) * (1.0 - grass_w);
	float seep = smoothstep(0.13, 0.24, texture(tex_noise, uv / 17.0 + vec2(0.43, 0.87)).r - 0.5) * (1.0 - grass_w);
	col *= 1.0 - wet * 0.34 - seep * 0.18;

	// Barrancos e a encosta da montanha.
	vec3 an = abs(wn);
	float side = smoothstep(0.35, 0.65, an.x / (an.x + an.z + 0.0001));
	vec3 face = mix(texture(tex_rock_face, v_wpos.xy * 0.075).rgb, texture(tex_rock_face, v_wpos.zy * 0.075).rgb, side);
	float strata = texture(tex_noise, vec2((v_wpos.x + v_wpos.z) / 240.0, v_wpos.y / 52.0)).r;
	vec3 rock = mix(c_rock_shade, c_rock_face, smoothstep(0.25, 0.75, strata)) * mix(vec3(1.0), face * 2.0, detail * 0.8);
	float rock_w = smoothstep(0.15, 0.36, slope + n_meso * 0.07 + n_fine * 0.05);
	col = mix(col, rock, rock_w);

	ALBEDO = col * (1.0 + n_macro * 0.22);
	float shine = clamp(wet + seep, 0.0, 1.0) * (1.0 - rock_w);
	// Encharcado brilha pouco: mais que isso o céu pinta a lama de azul.
	ROUGHNESS = mix(0.97, 0.68, shine);
	SPECULAR = mix(0.02, 0.1, shine);
	vec3 flat_n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	flat_n *= sign(dot(flat_n, NORMAL));
	NORMAL = normalize(mix(NORMAL, flat_n, 0.04 + rock_w * 0.3));
}
