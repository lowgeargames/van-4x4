shader_type spatial;
// WP-03C · Terreno da Serra. Camadas Poly Haven (detalhe 512 px, média neutra) tingidas pela paleta do jogo.
// Os pesos saem do vertex shader (grade de 2 m): a malha pronta guarda só a cor do WP-03B, e as fórmulas
// abaixo repetem as de tools/build_serra_world.gd para separar estrada, mata, margem e lama.
// Se o gerador mudar essas fórmulas, atualize as constantes e funções marcadas "gerador".
// WP-03C.1: rocha decidida pela inclinação, altitude em gradiente contínuo e bordas quebradas por
// textura de ruído (as antigas bordas por seno formavam uma grade de manchas redondas).

uniform sampler2D tex_grass : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_forest : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_road : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_gravel : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_mud : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_rock_ground : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_rock_face : filter_linear_mipmap, repeat_enable;
// Ruído sem emendas gerado pelo serra_art.gd.
uniform sampler2D tex_noise : filter_linear_mipmap, repeat_enable;

// Frequência espacial (1 / metros) de cada camada.
uniform float scale_grass = 0.15;
uniform float scale_forest = 0.13;
uniform float scale_road = 0.2;
uniform float scale_gravel = 0.24;
uniform float scale_mud = 0.2;
uniform float scale_rock = 0.11;
uniform float scale_face = 0.075;

uniform vec3 c_grass_a : source_color = vec3(0.31, 0.43, 0.19);
uniform vec3 c_grass_b : source_color = vec3(0.45, 0.52, 0.23);
uniform vec3 c_grass_gold : source_color = vec3(0.64, 0.54, 0.27);
uniform vec3 c_alpine : source_color = vec3(0.50, 0.48, 0.30);
uniform vec3 c_bare : source_color = vec3(0.55, 0.45, 0.27);
uniform vec3 c_lush : source_color = vec3(0.24, 0.38, 0.17);
uniform vec3 c_forest : source_color = vec3(0.24, 0.30, 0.15);
uniform vec3 c_forest_dry : source_color = vec3(0.38, 0.29, 0.17);
uniform vec3 c_road : source_color = vec3(0.60, 0.43, 0.29);
uniform vec3 c_gravel : source_color = vec3(0.62, 0.56, 0.46);
uniform vec3 c_mud : source_color = vec3(0.31, 0.21, 0.14);
uniform vec3 c_rock_ground : source_color = vec3(0.50, 0.46, 0.38);
uniform vec3 c_rock_face : source_color = vec3(0.50, 0.46, 0.39);
uniform vec3 c_rock_shade : source_color = vec3(0.35, 0.33, 0.29);
uniform vec3 c_wet : source_color = vec3(0.28, 0.23, 0.15);
uniform vec3 c_bed : source_color = vec3(0.15, 0.27, 0.26);

// WP-11B · asfalto do complexo de drift. A máscara vem de scripts/serra_drift.gd (R = distância até a
// borda em metros, G = zebra, B = pintura, A = borracha) e é a mesma que a van lê como piso.
uniform sampler2D tex_drift : filter_linear, repeat_disable;
uniform vec4 drift_rect = vec4(-336.0, 232.0, 692.0, 256.0); // canto (x, z) e tamanho
uniform vec3 c_asphalt : source_color = vec3(0.25, 0.255, 0.27);
uniform vec3 c_line : source_color = vec3(0.80, 0.78, 0.70);
uniform vec3 c_paint : source_color = vec3(0.86, 0.64, 0.14);
uniform vec3 c_curb : source_color = vec3(0.66, 0.17, 0.12);
// Bocas das entradas (x, z das duas): a linha de borda some ali, para a estrada de terra virar asfalto
// sem um contorno fechado.
uniform vec4 drift_mouths = vec4(90.0, 247.0, -262.0, 340.0);

// WP-12A · passagem para o pântano: dois trechos de terra batida até a borda oeste (scripts/serra_swamp.gd).
uniform vec2 pass_a[4];
uniform vec2 pass_b[4];

// Constantes do gerador (tools/build_serra_world.gd).
const vec2 LAKE = vec2(130.0, 8.0);
const vec2 RADII = vec2(94.0, 152.0);
const vec2 MUD_CENTER = vec2(211.0, 99.0);
const vec2 MUD_HALF = vec2(8.5, 4.5);
const float WATER = 35.0;

varying vec4 v_w;   // x estrada/pátio, y mata, z altura do piso, w umidade da margem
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

// WP-11A · lama da margem da represa. A mesma fórmula roda em scripts/serra_surfaces.gd (mud_at), que é
// quem decide a lama para a van; mantenha as duas iguais. Vale 1 na beira da água e some com a altura
// acima do nível d'água, até um alcance que varia ao longo da margem (faixa larga em prainhas, estreita
// onde a encosta é íngreme). Encostas íngremes e locais longe da represa ficam sem lama.
float shore_mud(vec2 p, float h, float slope) {
	float above = h - WATER;
	float wave = clamp(0.7 * (0.5 + 0.5 * sin(p.x / 27.0 + p.y / 19.0 + 1.7)) + 0.3 * (0.5 + 0.5 * sin(p.x / 11.0 - p.y / 14.0 + 0.4)), 0.0, 1.0);
	float reach = mix(0.7, 3.0, wave);
	float m = 1.0 - smoothstep(reach * 0.45, reach, above);
	m *= 1.0 - smoothstep(0.09, 0.2, slope);
	m *= 1.0 - smoothstep(1.35, 1.6, lake_radius(p));
	return m;
}

float segment_distance(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	return length(p - a - ab * clamp(dot(p - a, ab) / max(dot(ab, ab), 0.001), 0.0, 1.0));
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
	float shore_wet = shore_mud(p, h, 1.0 - clamp(normalize(MODEL_NORMAL_MATRIX * NORMAL).y, 0.0, 1.0));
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
	if (p.x < -300.0 && p.y > -140.0 && p.y < 40.0) {
		float way = 1000.0;
		for (int i = 0; i < 3; i++) {
			way = min(way, min(segment_distance(p, pass_a[i], pass_a[i + 1]), segment_distance(p, pass_b[i], pass_b[i + 1])));
		}
		dirt = max(dirt, 1.0 - smoothstep(2.6, 4.6, way));
	}
	v_w = vec4(dirt, forest, h, wet);
	// A lama da margem entra depois do cálculo da terra batida (que só conhece o banco do vau).
	v_m = vec4(max(mud, shore_wet), patch_w, patchy, bed);
	v_gold = smoothstep(0.64, 0.86, field);
	v_wpos = wp;
	v_wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

vec3 ratio(sampler2D t, vec2 uv, float strength) {
	return mix(vec3(1.0), texture(t, uv).rgb * 2.0, strength);
}

void fragment() {
	vec2 uv = v_wpos.xz;
	vec3 wn = normalize(v_wn);
	float slope = 1.0 - clamp(wn.y, 0.0, 1.0);
	float height = v_w.z;
	// Três escalas de ruído (centradas em zero): regiões, manchas e recorte das bordas.
	float n_macro = texture(tex_noise, uv / 310.0).r - 0.5;
	float n_meso = texture(tex_noise, uv.yx / 57.0 + vec2(0.37, 0.11)).r - 0.5;
	float n_fine = texture(tex_noise, uv / 13.0 + vec2(0.71, 0.53)).r - 0.5;
	// Longe da câmera o detalhe enfraquece para a repetição das texturas não aparecer.
	float detail = 1.0 - 0.65 * smoothstep(45.0, 240.0, length(VERTEX));

	// Pasto: verde fosco com variação ampla, palha dourada em faixas e campo de altitude.
	vec3 grass_tint = mix(c_grass_a, c_grass_b, smoothstep(0.15, 0.85, 0.5 + n_meso * 0.5 + n_macro * 0.3 + (v_m.y - 0.5) * 0.5));
	grass_tint = mix(grass_tint, c_grass_gold, v_gold * 0.5 * smoothstep(-0.35, 0.35, n_meso + 0.1));
	float alpine = smoothstep(88.0, 150.0, height + n_macro * 44.0 + n_meso * 14.0);
	grass_tint = mix(grass_tint, c_alpine, alpine);
#ifdef SIMPLE
	// Variante leve (Baixo e Muito baixo): uma leitura por família de textura. Os pesos e as bordas das
	// superfícies são os mesmos da completa, para o piso desenhado continuar valendo.
	vec3 grass_detail = ratio(tex_grass, uv * scale_grass, detail);
	vec3 stone_detail = grass_detail;
	vec3 forest_detail = grass_detail;
	vec3 road_detail = ratio(tex_road, uv * scale_road, detail);
	vec3 gravel_detail = road_detail;
	vec3 mud_detail = ratio(tex_mud, uv * scale_mud, detail);
	vec3 bed_detail = mud_detail;
	float n_cover = n_macro * 0.8;
#else
	// Cada textura é lida uma vez e reaproveitada pelas camadas que a usam.
	vec3 grass_detail = ratio(tex_grass, uv * scale_grass, detail);
	vec3 stone_detail = ratio(tex_rock_ground, uv * scale_rock, detail);
	vec3 forest_detail = ratio(tex_forest, uv * scale_forest, detail);
	vec3 road_detail = ratio(tex_road, uv * scale_road, detail);
	vec3 gravel_detail = ratio(tex_gravel, uv * scale_gravel, detail);
	vec3 mud_detail = ratio(tex_mud, uv * scale_mud, detail);
	vec3 bed_detail = ratio(tex_mud, uv * scale_mud * 0.7, detail);
	float n_cover = texture(tex_noise, uv / 143.0 + vec2(0.53, 0.19)).r - 0.5;
#endif
	vec3 col = grass_tint * grass_detail;

	// Cobertura variada: capim seco com terra à mostra e manchas de vegetação mais viçosa.
	float bare = smoothstep(0.1, 0.27, n_cover + n_fine * 0.22) * (1.0 - alpine);
	col = mix(col, c_bare * stone_detail, bare * 0.55);
	float lush = smoothstep(0.1, 0.28, -n_cover + n_fine * 0.18) * (1.0 - alpine);
	col = mix(col, c_lush * grass_detail, lush * 0.6);

	// Solo florestal, mais escuro e com folhas secas.
	float forest_w = smoothstep(0.16, 0.66, v_w.y + n_meso * 0.45 + n_fine * 0.25);
	vec3 forest_col = mix(c_forest, c_forest_dry, smoothstep(0.35, 0.8, 0.5 + n_fine + (0.5 - v_m.y) * 0.5));
	col = mix(col, forest_col * forest_detail, forest_w);

	// Solo pedregoso: aparece com a inclinação e no alto, sempre em gradiente largo.
	float stony = smoothstep(0.06, 0.24, slope + n_meso * 0.05) * mix(0.45, 0.9, alpine);
	stony = max(stony, smoothstep(125.0, 190.0, height + n_macro * 36.0) * 0.65);
	col = mix(col, c_rock_ground * stone_detail, stony);

	// Encostas íngremes são rocha: projeção em X ou Z conforme a normal, com bandas de tom.
	vec3 an = abs(wn);
	float side = smoothstep(0.35, 0.65, an.x / (an.x + an.z + 0.0001));
#ifdef SIMPLE
	vec3 face_tex = texture(tex_rock_face, vec2(side > 0.5 ? v_wpos.z : v_wpos.x, v_wpos.y) * scale_face).rgb;
	float strata = n_macro + 0.5;
#else
	vec3 face_tex = mix(texture(tex_rock_face, v_wpos.xy * scale_face).rgb, texture(tex_rock_face, v_wpos.zy * scale_face).rgb, side);
	float strata = texture(tex_noise, vec2((v_wpos.x + v_wpos.z) / 240.0, height / 52.0)).r;
#endif
	vec3 face_col = mix(c_rock_shade, c_rock_face, smoothstep(0.25, 0.75, strata * 0.65 + (n_meso + 0.5) * 0.35)) * mix(vec3(1.0), face_tex * 2.0, detail * 0.8);
	// Tufos e líquen nas partes menos íngremes ligam a rocha ao campo em volta.
	face_col = mix(face_col, grass_tint, (1.0 - smoothstep(0.22, 0.42, slope)) * 0.45 * smoothstep(-0.2, 0.25, n_meso + n_fine * 0.5));
	float face_w = smoothstep(0.14, 0.38, slope + n_meso * 0.07 + n_fine * 0.05);
	col = mix(col, face_col, face_w);

	// Margem úmida e leito submerso (a água fica por cima, com transparência).
	col = mix(col, c_wet * mud_detail, v_w.w * 0.85 * (1.0 - face_w));
	col = mix(col, c_bed * bed_detail, v_m.w);

	// Estrada e pátios: terra compactada; cascalho em altitude e em manchas; lama no banco.
	float road_w = smoothstep(0.40, 0.60, v_w.x + n_fine * 0.45);
	float gravel_zone = max(smoothstep(78.0, 112.0, height), smoothstep(0.50, 0.82, v_m.z) * 0.95);
	float gravel_w = smoothstep(0.30, 0.70, gravel_zone + n_fine * 0.6);
	vec3 road_col = c_road * road_detail;
	vec3 gravel_col = c_gravel * gravel_detail;
	vec3 surface = mix(road_col, gravel_col, gravel_w);
	surface = mix(surface, c_wet * 1.3, v_w.w * 0.5);
	// Borda escurecida onde a terra encontra o pasto (sulco de pisoteio).
	float rim = smoothstep(0.22, 0.42, v_w.x + n_fine * 0.45) * (1.0 - road_w);
	col *= 1.0 - 0.16 * rim;
	col = mix(col, surface, road_w * (1.0 - face_w * 0.8) * (1.0 - v_m.w));
	// Solo úmido na borda externa da lama (vegetação -> úmido -> lama -> água), sem mudar a física.
	col = mix(col, c_wet * mud_detail, smoothstep(0.02, 0.4, v_m.x + n_fine * 0.35) * 0.55 * (1.0 - face_w));
	float mud_w = smoothstep(0.3, 0.62, v_m.x + n_fine * 0.5);
	col = mix(col, c_mud * mud_detail, mud_w);

	// Variação ampla de luminosidade separa os planos e quebra a repetição.
	col *= 1.0 + n_macro * 0.2 + n_meso * 0.04;

	// Asfalto: cinza escuro com grão, manchas, remendos, trincas e marcas de pneu; borda gasta, com
	// brita do acostamento; linhas, pinturas e zebras por cima.
	vec4 drift = texture(tex_drift, (uv - drift_rect.xy) / drift_rect.zw);
	float edge = (drift.r - 0.5) * 24.0;
	float aa = max(fwidth(edge), 0.03);
	float asphalt = 1.0 - smoothstep(-aa, aa, edge + n_fine * 0.45);
	if (asphalt > 0.001) {
#ifdef SIMPLE
		float grain = 0.0;
		vec3 tar = c_asphalt * (1.0 + n_meso * 0.54 + n_macro * 0.12);
#else
		float grain = texture(tex_gravel, uv * 0.85).r - 0.5;
		float worn = texture(tex_noise, uv / 41.0 + vec2(0.2, 0.7)).r - 0.5;
		vec3 tar = c_asphalt * (1.0 + n_meso * 0.2 + worn * 0.34 + grain * 0.45 * detail + n_macro * 0.12);
		float mended = smoothstep(0.17, 0.19, texture(tex_noise, uv / 67.0 + vec2(0.9, 0.3)).r - 0.5);
		tar = mix(tar, c_asphalt * 0.82, mended * 0.55);
		float crack = 1.0 - smoothstep(0.004, 0.013, abs(texture(tex_noise, uv / 29.0 + vec2(0.4, 0.15)).r - 0.5));
		tar *= 1.0 - crack * 0.32 * smoothstep(0.0, 0.18, worn) * detail;
#endif
		tar *= 1.0 - drift.a * clamp(0.6 + n_fine * 0.7, 0.0, 0.75);
		tar = mix(tar, c_gravel * 0.72, smoothstep(-1.3, 0.1, edge + n_fine * 1.6) * 0.4);
		float wear = clamp(0.82 + n_fine * 0.7 + grain * 0.3, 0.35, 1.0);
		float line = smoothstep(-1.0 - aa, -1.0 + aa, edge) * (1.0 - smoothstep(-0.62 - aa, -0.62 + aa, edge));
		line *= smoothstep(7.0, 15.0, min(distance(uv, drift_mouths.xy), distance(uv, drift_mouths.zw)));
		tar = mix(tar, c_line, line * wear);
		tar = mix(tar, drift.b > 0.75 ? c_paint : c_line, smoothstep(0.2, 0.34, drift.b) * wear);
		tar = mix(tar, (drift.g > 0.75 ? c_curb : c_line) * (0.85 + 0.15 * wear), smoothstep(0.2, 0.34, drift.g));
		col = mix(col, tar, asphalt);
	}

	ALBEDO = col;
	ROUGHNESS = mix(mix(1.0, 0.65, mud_w), 0.8, asphalt);
	SPECULAR = mix(mix(0.0, 0.25, mud_w), 0.2, asphalt);
	// Facetas só onde o relevo é íngreme (rocha), para o ar "low-poly" sem marcar os gramados.
	float facet = clamp(0.04 + face_w * 0.3 + stony * 0.08, 0.0, 1.0) * (1.0 - asphalt);
	vec3 flat_n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	// O sinal de dFdy muda entre APIs gráficas (no Compatibility a normal saía invertida e a rocha
	// apagava com borda dura onde o peso passava de 0,5): alinhe sempre com a normal suave.
	flat_n *= sign(dot(flat_n, NORMAL));
	NORMAL = normalize(mix(NORMAL, flat_n, facet));
}
