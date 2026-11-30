shader_type spatial;
render_mode specular_disabled;
// Material único da van: pintura, cromados, vidros, borracha e lanternas saem dos dados por vértice,
// para a carroceria e cada roda custarem uma chamada de desenho.
// COLOR = cor; UV = (quanto desgasta, brilho próprio). Sem especular, como as instalações: painéis
// planos estouravam em branco quando o sol batia no ângulo.

uniform vec3 dust : source_color = vec3(0.55, 0.40, 0.27);
uniform vec3 rust : source_color = vec3(0.42, 0.20, 0.09);
uniform float rust_amount : hint_range(0.0, 1.0) = 0.42;
uniform float dust_amount : hint_range(0.0, 1.0) = 0.42;
// Centro dos arcos de roda na carroceria: distância em Z ao meio e altura.
uniform vec2 arch = vec2(1.45, -0.04);

varying vec3 v_pos;
varying vec2 v_wear;

void vertex() {
	v_pos = VERTEX;
	v_wear = UV;
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

void fragment() {
	vec3 col = COLOR.rgb;
	float wear = v_wear.x;
	float stain = 0.0;
	float low = 0.0;
	if (wear > 0.001) {
		// Tinta queimada de sol em manchas largas.
		float broad = noise(v_pos * 1.7);
		col *= 1.0 + (broad - 0.5) * 0.14 * wear;
		// Ferrugem onde a água e a pedra batem: arcos, soleira e calha do teto.
		float ring = distance(vec2(abs(v_pos.z), v_pos.y), arch);
		float zone = max(1.0 - smoothstep(0.57, 0.69, ring), 1.0 - smoothstep(0.04, 0.2, v_pos.y));
		zone = max(zone, (1.0 - smoothstep(0.01, 0.07, abs(v_pos.y - 1.27))) * 0.55);
		float grain = noise(v_pos * 8.0) * 0.65 + noise(v_pos * 23.0) * 0.35;
		float spots = smoothstep(0.57, 0.68, grain) * zone;
		float chips = smoothstep(0.81, 0.85, grain) * 0.3;
		stain = clamp(max(spots, chips) * wear * rust_amount * 2.0, 0.0, 1.0);
		col = mix(col, rust * (0.65 + grain * 0.7), stain);
		// Poeira da estrada subindo pela parte de baixo.
		low = (1.0 - smoothstep(-0.02, 0.46, v_pos.y + (broad - 0.5) * 0.24)) * wear;
		col = mix(col, dust, low * dust_amount);
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = col * v_wear.y;
}
