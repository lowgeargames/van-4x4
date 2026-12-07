shader_type spatial;
// WP-12A · Água barrenta do pântano: turva, quase opaca no meio e rala na beira, sem leitura de tela.
// A cor do vértice traz em R a distância relativa à beira (0 no meio, 1 na margem).
// Sem o reflexo do céu: com ele a água saía branca e azulada no Compatibility.
render_mode blend_mix, depth_draw_opaque, cull_back, specular_disabled;

uniform sampler2D tex_noise : filter_linear_mipmap, repeat_enable;
uniform vec3 c_deep : source_color = vec3(0.19, 0.115, 0.045);
uniform vec3 c_shallow : source_color = vec3(0.37, 0.24, 0.095);
uniform vec3 c_glint : source_color = vec3(0.68, 0.57, 0.34);
uniform vec3 c_scum : source_color = vec3(0.27, 0.24, 0.07);
uniform vec3 c_sheen : source_color = vec3(0.37, 0.33, 0.2);

varying vec3 v_wpos;
varying float v_edge;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_edge = COLOR.r;
}

void fragment() {
	vec2 uv = v_wpos.xz;
	float a = texture(tex_noise, uv / 9.0 + TIME * vec2(0.011, 0.007)).r - 0.5;
	float b = texture(tex_noise, uv.yx / 5.0 - TIME * vec2(0.009, 0.013)).r - 0.5;
	float wide = texture(tex_noise, uv / 37.0).r - 0.5;
	vec3 col = mix(c_deep, c_shallow, smoothstep(0.55, 1.0, v_edge + wide * 0.5));
	float scum = smoothstep(0.11, 0.22, texture(tex_noise, uv / 23.0 + vec2(0.61, 0.23)).r - 0.5 + (v_edge - 0.7) * 0.25);
	col = mix(col, c_scum, scum * 0.8);
	vec3 normal = normalize(vec3((a + b) * 0.35, 1.0, (a - b) * 0.35));
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	// Rasante, devolve um reflexo oliva; as marolas riscam a superfície de claro. Tudo em tom de barro.
	float ripple = texture(tex_noise, vec2(uv.x / 14.0, uv.y / 2.6) + TIME * vec2(0.006, 0.019)).r - 0.5;
	float glint = smoothstep(0.17, 0.27, ripple + a * 0.3) * (1.0 - scum);
	ALBEDO = mix(mix(col, c_sheen, fresnel * 0.75), c_glint, glint * 0.55);
	ROUGHNESS = 1.0;
	ALPHA = mix(0.95, 0.5, smoothstep(0.82, 1.0, v_edge));
}
