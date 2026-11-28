shader_type spatial;
// WP-03C · Terreno da Serra. Camadas Poly Haven (detalhe 512 px, média neutra) tingidas pela paleta do jogo.
// Os pesos saem do vertex shader (grade de 2 m): a malha pronta guarda só a cor do WP-03B, e as fórmulas
// abaixo repetem as de tools/build_serra_world.gd para separar estrada, mata, rocha, margem e lama.
// Se o gerador mudar essas fórmulas, atualize as constantes e funções marcadas "gerador".

uniform sampler2D tex_grass : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_forest : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_road : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_gravel : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_mud : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_rock_ground : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_rock_face : filter_linear_mipmap, repeat_enable;

// Frequência espacial (1 / metros) de cada camada.
uniform float scale_grass = 0.15;
uniform float scale_forest = 0.13;
uniform float scale_road = 0.2;
uniform float scale_gravel = 0.24;
uniform float scale_mud = 0.2;
uniform float scale_rock = 0.11;
uniform float scale_face = 0.09;

uniform vec3 c_grass_a : source_color = vec3(0.37, 0.56, 0.20);
uniform vec3 c_grass_b : source_color = vec3(0.62, 0.64, 0.24);
uniform vec3 c_grass_gold : source_color = vec3(0.82, 0.62, 0.22);
uniform vec3 c_forest : source_color = vec3(0.25, 0.39, 0.15);
uniform vec3 c_forest_dry : source_color = vec3(0.46, 0.34, 0.17);
uniform vec3 c_road : source_color = vec3(0.70, 0.47, 0.27);
uniform vec3 c_gravel : source_color = vec3(0.68, 0.62, 0.50);
uniform vec3 c_mud : source_color = vec3(0.34, 0.20, 0.13);
uniform vec3 c_rock_ground : source_color = vec3(0.60, 0.57, 0.50);
uniform vec3 c_rock_face : source_color = vec3(0.56, 0.55, 0.53);
uniform vec3 c_wet : source_color = vec3(0.30, 0.25, 0.16);
uniform vec3 c_bed : source_color = vec3(0.17, 0.33, 0.32);

// Constantes do gerador (tools/build_serra_world.gd).
const vec2 LAKE = vec2(130.0, 8.0);
const vec2 RADII = vec2(94.0, 152.0);
const vec2 MUD_CENTER = vec2(211.0, 99.0);
const vec2 MUD_HALF = vec2(8.5, 4.5);
const float WATER = 35.0;

varying vec4 v_w;   // x estrada/pátio, y mata, z rocha de altitude, w umidade da margem
varying vec4 v_m;   // x lama, y mancha de pasto, z mancha de cascalho, w leito submerso
varying float v_gold;
varying vec3 v_wpos;
varying vec3 v_wn;

// gerador: forest()
float forest_mask(vec2 p) {
	float west = abs(p.x + 310.0 - 44.0 * sin(p.y / 74.0));
	float woods = (1.0 - smoothstep(55.0, 168.0, west)) * (1.0 - smoothstep(205.0, 355.0, abs(p.y - 23.0)));
	float north = (1.0 - smoothstep(35.0, 98.0, abs(p.y + 206.0 - 31.0 * sin(p.x / 77.0)))) * (1.0 - smoothstep(200.0, 390.0, abs(p.x)));
	float shore = (1.0 - smoothstep(27.0, 85.0, abs(p.x - 249.0 - 14.0 * sin(p.y / 46.0)))) * (1.0 - smoothstep(122.0, 224.0, abs(p.y)));
	return max(woods, max(north, shore)) * (0.65 + 0.35 * sin(p.x / 39.0 + p.y / 52.0) * cos(p.y / 61.0));
}

// gerador: lake_radius()
float lake_radius(vec2 p) {
	vec2 uv = (p - LAKE) / RADII;
	return max(length(uv), max(dot(uv, vec2(-0.82, -0.57)) / 0.77, dot(uv, vec2(0.82, -0.58)) / 0.85));
}

// Ruído orgânico barato para irregularizar margens (sem leitura de textura).
float wobble(vec2 p) {
	return sin(p.x * 0.83 + sin(p.y * 0.61) * 1.7) * sin(p.y * 0.77 + sin(p.x * 0.53) * 1.9);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = wp.xz;
	float h = wp.y;
	float patch_w = 0.5 + 0.5 * sin(p.x / 48.0 + p.y / 72.0) * cos(p.y / 58.0);
	float forest = forest_mask(p);
	float rock_h = smoothstep(87.0, 144.0, h) * (0.5 + 0.5 * patch_w);
	float r = lake_radius(p);
	float shore = 1.0 - smoothstep(1.0, 1.13, r);
	vec2 bank = abs(p - MUD_CENTER) - MUD_HALF;
	float mud = 1.0 - smoothstep(-1.5, 2.0, max(bank.x, bank.y));
	// Recompõe a cor base do gerador e resolve quanto do vértice é "terra batida".
	vec3 c0 = mix(vec3(0.28, 0.365, 0.20), vec3(0.49, 0.49, 0.28), patch_w);
	vec3 c1 = mix(c0, vec3(0.235, 0.31, 0.21), forest * 0.78);
	vec3 c2 = mix(c1, vec3(0.49, 0.48, 0.42), rock_h);
	vec3 c3 = mix(c2, vec3(0.42, 0.36, 0.255), shore);
	vec3 c4 = (COLOR.rgb - mud * vec3(0.31, 0.22, 0.15)) / max(1.0 - mud, 0.05);
	vec3 toward = vec3(0.55, 0.39, 0.245) - c3;
	float dirt = clamp(dot(c4 - c3, toward) / max(dot(toward, toward), 0.004), 0.0, 1.0);
	if (mud > 0.9) {
		dirt = 0.0;
	}
	float patchy = (0.5 + 0.5 * sin(p.x / 23.0 + 1.3) * sin(p.y / 29.0 - 0.7)) * (0.5 + 0.5 * sin(p.x / 61.0 - p.y / 47.0));
	float field = 0.5 + 0.5 * sin(p.x / 83.0 + 1.7) * cos(p.y / 71.0 - 0.6);
	float wet = 1.0 - smoothstep(0.2, 3.6, h - WATER);
	float bed = 1.0 - smoothstep(WATER - 1.2, WATER + 0.1, h);
	v_w = vec4(dirt, forest, rock_h, wet);
	v_m = vec4(mud, patch_w, patchy, bed);
	v_gold = smoothstep(0.64, 0.86, field);
	v_wpos = wp;
	v_wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

vec3 ratio(sampler2D t, vec2 uv) {
	return texture(t, uv).rgb * 2.0;
}

void fragment() {
	vec2 uv = v_wpos.xz;
	vec3 wn = normalize(v_wn);
	float slope = 1.0 - clamp(wn.y, 0.0, 1.0);
	float edge_n = wobble(uv) * 0.28;

	// Pasto: verde fresco, amarelado por manchas e dourado em faixas amplas.
	vec3 grass_tint = mix(c_grass_a, c_grass_b, smoothstep(0.25, 0.85, v_m.y * 0.55 + v_m.z * 0.45));
	grass_tint = mix(grass_tint, c_grass_gold, v_gold * 0.65);
	vec3 col = grass_tint * ratio(tex_grass, uv * scale_grass);

	// Solo florestal (mais escuro e com agulhas secas), com margem irregular.
	float forest_w = smoothstep(0.2, 0.62, v_w.y + edge_n);
	vec3 forest_col = mix(c_forest, c_forest_dry, 0.35 * (1.0 - v_m.y)) * ratio(tex_forest, uv * scale_forest);
	col = mix(col, forest_col, forest_w);

	// Rocha de altitude e encostas íngremes (projeção em X/Z conforme a normal).
	float rock_w = smoothstep(0.3, 0.75, v_w.z + edge_n);
	vec3 rock_col = c_rock_ground * ratio(tex_rock_ground, uv * scale_rock);
	col = mix(col, rock_col, rock_w);
	vec3 an = abs(wn);
	vec2 uv_x = v_wpos.zy * scale_face;
	vec2 uv_z = v_wpos.xy * scale_face;
	vec3 face_col = c_rock_face * mix(ratio(tex_rock_face, uv_z), ratio(tex_rock_face, uv_x), an.x / (an.x + an.z + 0.0001));
	float face_w = smoothstep(0.17, 0.40, slope + edge_n * 0.25);
	col = mix(col, face_col, face_w);

	// Margem úmida e leito submerso (a água fica por cima, com transparência).
	col = mix(col, c_wet * ratio(tex_mud, uv * scale_mud), v_w.w * 0.85 * (1.0 - face_w));
	col = mix(col, c_bed * ratio(tex_mud, uv * scale_mud * 0.7), v_m.w);

	// Estrada e pátios: terra compactada; cascalho em altitude e em manchas; lama no banco.
	float road_w = smoothstep(0.40, 0.60, v_w.x + edge_n * 1.1);
	float gravel_zone = max(smoothstep(78.0, 112.0, v_wpos.y), smoothstep(0.50, 0.82, v_m.z) * 0.95);
	float gravel_w = smoothstep(0.35, 0.65, gravel_zone + edge_n * 1.4);
	vec3 road_col = c_road * ratio(tex_road, uv * scale_road);
	vec3 gravel_col = c_gravel * ratio(tex_gravel, uv * scale_gravel);
	vec3 surface = mix(road_col, gravel_col, gravel_w);
	surface = mix(surface, c_wet * 1.3, v_w.w * 0.5);
	// Borda escurecida onde a terra encontra o pasto (sulco de pisoteio).
	float rim = smoothstep(0.30, 0.42, v_w.x + edge_n * 1.1) * (1.0 - road_w);
	col *= 1.0 - 0.22 * rim;
	col = mix(col, surface, road_w * (1.0 - face_w * 0.8) * (1.0 - v_m.w));
	float mud_w = smoothstep(0.3, 0.62, v_m.x + edge_n * 0.8);
	col = mix(col, c_mud * ratio(tex_mud, uv * scale_mud), mud_w);

	// Variação ampla de luminosidade evita a repetição visível.
	col *= 0.92 + 0.14 * v_m.y + 0.06 * wobble(uv * 0.17);

	ALBEDO = col;
	ROUGHNESS = mix(1.0, 0.65, mud_w);
	SPECULAR = mix(0.0, 0.25, mud_w);
	// Facetas só onde o relevo é íngreme (rocha), para o ar "low-poly" sem marcar os gramados.
	float facet = clamp(0.10 + face_w * 0.75 + rock_w * 0.25, 0.0, 1.0);
	vec3 flat_n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = normalize(mix(NORMAL, flat_n, facet));
}
