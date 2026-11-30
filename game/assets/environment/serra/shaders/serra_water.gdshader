shader_type spatial;
render_mode blend_mix, cull_back;
// WP-03C · Superfície da represa. A profundidade vem da cor de vértice do gerador (centro escuro, borda clara).
// Só apresentação: a Area3D, o volume e a lama continuam sendo os do WP-03B.

uniform vec3 c_deep : source_color = vec3(0.04, 0.22, 0.31);
uniform vec3 c_mid : source_color = vec3(0.07, 0.40, 0.43);
uniform vec3 c_shallow : source_color = vec3(0.30, 0.60, 0.50);
uniform vec3 c_foam : source_color = vec3(0.90, 0.95, 0.90);
uniform float ripple_speed = 0.45;
uniform sampler2D tex_noise : filter_linear_mipmap, repeat_enable;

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
	// Ao longe as ondas achatam, para o reflexo não virar listras.
	float chop = 0.04 * (1.0 - 0.8 * smoothstep(40.0, 200.0, length(VERTEX)));
	vec3 world_n = normalize(vec3(-g.x * chop, 1.0, -g.y * chop));
	NORMAL = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);

	float shallow = smoothstep(0.10, 0.95, v_depth);
	vec3 col = mix(c_deep, c_mid, smoothstep(0.0, 0.5, v_depth));
	col = mix(col, c_shallow, smoothstep(0.55, 0.98, v_depth));
	// Manchas de vento e espuma pela textura de ruído, que não forma listras regulares.
	float bands = texture(tex_noise, q / 90.0 + vec2(t * 0.012, -t * 0.007)).r;
	col *= 0.88 + 0.24 * bands;
	float fnoise = texture(tex_noise, q / 9.0 + vec2(-t * 0.03, t * 0.05)).r;
	// WP-04B: marolas pequenas e brilhantes, e a espuma da margem em duas faixas que vão e voltam.
	float ripple = texture(tex_noise, q / 4.2 + vec2(t * 0.09, t * 0.06)).r;
	col += c_foam * smoothstep(0.66, 0.80, ripple * 0.6 + fnoise * 0.45) * 0.09;
	float lap = sin(v_depth * 46.0 - t * 4.2 + fnoise * 5.0);
	float edge = smoothstep(0.93, 1.0, v_depth) * smoothstep(0.38, 0.58, fnoise);
	float band = smoothstep(0.80, 0.88, v_depth) * (1.0 - smoothstep(0.93, 0.97, v_depth)) * smoothstep(0.55, 0.95, lap);
	float foam = clamp(edge + band * 0.7, 0.0, 1.0);
	col = mix(col, c_foam, foam * 0.8);

	ALBEDO = col;
	ROUGHNESS = 0.12;
	METALLIC = 0.0;
	SPECULAR = 0.6;
	ALPHA = clamp(mix(0.90, 0.62, shallow) + foam * 0.35, 0.0, 1.0);
}
