shader_type spatial;
render_mode blend_mix, cull_back;
// WP-03C · Superfície da represa. A profundidade vem da cor de vértice do gerador (centro escuro, borda clara).
// Só apresentação: a Area3D, o volume e a lama continuam sendo os do WP-03B.

uniform vec3 c_deep : source_color = vec3(0.04, 0.26, 0.36);
uniform vec3 c_mid : source_color = vec3(0.10, 0.50, 0.52);
uniform vec3 c_shallow : source_color = vec3(0.44, 0.76, 0.62);
uniform vec3 c_foam : source_color = vec3(0.93, 0.97, 0.91);
uniform float ripple_speed = 0.45;

varying vec3 v_wpos;
varying float v_depth;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// 0 = fundo (cor 0,065), 1 = margem (cor 0,32).
	v_depth = clamp((COLOR.r - 0.065) / 0.255, 0.0, 1.0);
}

void fragment() {
	float t = TIME * ripple_speed;
	vec2 q = v_wpos.xz;
	vec2 g = vec2(0.9, 0.4) * cos(dot(q, vec2(0.9, 0.4)) * 0.31 + t * 2.1);
	g += vec2(-0.5, 0.85) * cos(dot(q, vec2(-0.5, 0.85)) * 0.47 - t * 1.7) * 0.7;
	g += vec2(0.2, -0.95) * cos(dot(q, vec2(0.2, -0.95)) * 0.83 + t * 2.9) * 0.4;
	vec3 world_n = normalize(vec3(-g.x * 0.05, 1.0, -g.y * 0.05));
	NORMAL = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);

	float shallow = smoothstep(0.10, 0.95, v_depth);
	vec3 col = mix(c_deep, c_mid, smoothstep(0.0, 0.5, v_depth));
	col = mix(col, c_shallow, smoothstep(0.55, 0.98, v_depth));
	float bands = 0.5 + 0.5 * sin(q.x * 0.21 + sin(q.y * 0.17 + t) * 2.0) * sin(q.y * 0.19 - t * 0.7);
	col *= 0.92 + 0.16 * bands;
	float fnoise = 0.5 + 0.5 * sin(q.x * 1.9 + t * 3.0) * sin(q.y * 1.7 - t * 2.3);
	float foam = smoothstep(0.93, 1.0, v_depth) * smoothstep(0.25, 0.75, fnoise);
	col = mix(col, c_foam, foam * 0.75);

	ALBEDO = col;
	ROUGHNESS = 0.12;
	METALLIC = 0.0;
	SPECULAR = 0.6;
	ALPHA = clamp(mix(0.90, 0.62, shallow) + foam * 0.35, 0.0, 1.0);
}
