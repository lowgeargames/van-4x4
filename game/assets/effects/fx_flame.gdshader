shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// WP-04B · Fogo do turbo: casca pontuda presa à boca do escapamento. UV.y vai da boca (0) à ponta
// (1); o ruído muda comprimento e contorno, e a ponta se rasga em pedaços.

// Tempo vindo do script, para o fogo parar junto com a pausa.
uniform float time = 0.0;
uniform float length_m = 1.5;
uniform float strength = 1.0;
uniform float curl = 0.22;
uniform vec3 color_base : source_color = vec3(1.0, 0.92, 0.45);
uniform vec3 color_mid : source_color = vec3(1.0, 0.45, 0.04);
uniform vec3 color_tip : source_color = vec3(0.85, 0.08, 0.02);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	float s = UV.y;
	float wobble = noise(vec2(UV.x * 9.0, s * 3.0 - time * 17.0)) - 0.5;
	VERTEX.xy *= 1.0 + wobble * 1.3 * s + 0.12 * sin(time * 47.0 + UV.x * 25.0) * step(0.01, s);
	VERTEX.z *= length_m * (0.72 + 0.56 * noise(vec2(time * 13.0, floor(UV.x * 5.0))));
	// A língua sobe um pouco: de trás e do alto ela continua lendo como chama.
	VERTEX.y += s * s * curl * length_m + wobble * 0.18 * s;
}

void fragment() {
	float s = UV.y;
	vec3 col = s < 0.4 ? mix(color_base, color_mid, s / 0.4) : mix(color_mid, color_tip, (s - 0.4) / 0.6);
	float torn = noise(vec2(UV.x * 14.0, s * 7.0 - time * 21.0)) - 0.5;
	ALBEDO = col * 1.15;
	ALPHA = strength * (1.0 - smoothstep(0.62, 0.95, s + torn * 0.65));
}
