shader_type sky;
// WP-03C · Céu diurno estilizado: gradiente suave, nuvens baixas em manchas e halo do sol.
// Estático (sem TIME) para o Compatibility não redesenhar o cubemap a cada quadro.
// sun_dir deve apontar do observador para o sol: é o oposto da direção de DirectionalLight3D (-Z da luz).

uniform vec3 top_color : source_color = vec3(0.22, 0.47, 0.76);
uniform vec3 mid_color : source_color = vec3(0.50, 0.74, 0.92);
uniform vec3 horizon_color : source_color = vec3(0.82, 0.86, 0.89);
uniform vec3 ground_color : source_color = vec3(0.45, 0.52, 0.42);
uniform vec3 cloud_color : source_color = vec3(1.0, 0.97, 0.92);
uniform vec3 cloud_shadow : source_color = vec3(0.70, 0.76, 0.86);
uniform vec3 sun_dir = vec3(-0.567, 0.530, 0.630);
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.46;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p = p * 2.03 + vec2(17.3, 9.1);
		a *= 0.5;
	}
	return s;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 col;
	if (d.y >= 0.0) {
		col = mix(horizon_color, mid_color, smoothstep(0.0, 0.32, d.y));
		col = mix(col, top_color, smoothstep(0.25, 0.95, pow(d.y, 0.6)));
		vec2 cp = d.xz / (d.y + 0.2) * 1.5;
		float n = fbm(cp * 0.6);
		float c = smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.2, n);
		c *= smoothstep(0.02, 0.2, d.y);
		vec3 cc = mix(cloud_shadow, cloud_color, smoothstep(0.35, 0.8, n) * 0.7 + 0.3);
		col = mix(col, cc, c * 0.92);
		float s = max(dot(d, normalize(sun_dir)), 0.0);
		col += vec3(1.0, 0.88, 0.62) * (pow(s, 24.0) * 0.30 + pow(s, 700.0) * 1.4);
	} else {
		col = mix(horizon_color * 0.94, ground_color, (1.0 - smoothstep(-0.25, 0.0, d.y)));
	}
	COLOR = col;
}
