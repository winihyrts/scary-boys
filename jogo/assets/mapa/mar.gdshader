shader_type spatial;
// Água da ilha: superfície ondulando (malha subdividida), cor mais clara no raso, espuma que vem em faixas
// rolando até a praia (a distância até a costa vem numa textura feita do mapa) e brilho nas cristas.
uniform vec3 raso = vec3(0.24, 0.6, 0.62);
uniform vec3 medio = vec3(0.15, 0.42, 0.53);
uniform vec3 fundo = vec3(0.08, 0.26, 0.38);
uniform sampler2D costa : filter_linear, repeat_disable; // distância até a terra (0..8 células → 0..1)
uniform vec2 mapa_tam = vec2(428.0, 352.0); // tamanho do mapa em metros
uniform float lago = 0.0; // 1 = lago/riacho (sem espuma de praia)
uniform float altura_onda = 0.07;
uniform vec3 cor_ceu = vec3(0.55, 0.75, 0.85); // reflexo do céu nas bordas (fresnel)
uniform float brilho = 1.0; // brilhinhos do sol na água (0 desliga)

varying vec3 v_world;

float ondas(vec2 p, float t) {
	return sin(p.x * 0.35 + t * 1.3) * 0.5 + sin(p.y * 0.28 - t * 1.1) * 0.35 + sin((p.x + p.y) * 0.6 + t * 2.1) * 0.15;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += ondas(w.xz, TIME) * altura_onda / max(length(MODEL_MATRIX[1].xyz), 0.001);
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 w = v_world;
	float t = TIME;
	float d = 8.0;
	if (lago < 0.5) {
		vec2 uv = w.xz / mapa_tam;
		if (uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0) {
			d = texture(costa, uv).r * 8.0;
		}
	} else {
		d = 2.5;
	}
	float a = sin(w.x * 0.21 + t * 0.8) * sin(w.z * 0.17 - t * 0.6);
	vec3 col = mix(fundo, medio, a * 0.25 + 0.6);
	col = mix(col, raso, (1.0 - smoothstep(0.0, 3.2, d)) * 0.85); // raso perto da costa
	// faixas de onda vindo até a praia
	float fase = d * 1.35 + t * 1.25 + sin(w.x * 0.15 + w.z * 0.11) * 0.8;
	float faixa = smoothstep(0.86, 0.97, sin(fase) * 0.5 + 0.5) * (1.0 - smoothstep(0.4, 4.0, d));
	// espuma batendo na beira
	float beira = (1.0 - smoothstep(0.15, 0.75, d)) * (0.6 + 0.4 * sin(t * 2.0 + w.x * 0.9 + w.z * 0.7));
	// brilho nas cristas lá no fundo
	float b = sin((w.x + w.z) * 0.7 + t * 1.5) * sin((w.x - w.z) * 0.53 - t * 1.1);
	col += vec3(0.07, 0.09, 0.09) * smoothstep(0.75, 1.0, b);
	float espuma = clamp(max(faixa * 0.85, beira) * (1.0 - lago), 0.0, 1.0);
	col = mix(col, vec3(0.92, 0.97, 0.98), espuma);
	vec3 nw = normalize(vec3(cos(w.x * 0.35 + t * 1.3) * 0.12 + b * 0.04, 1.0, cos(w.z * 0.28 - t * 1.1) * 0.1));
	// micro-ondas: duas camadas de seno cruzadas, baratas, quebram a superfície lisa
	vec2 m = w.xz * 2.3;
	nw.xz += vec2(sin(m.x + t * 2.7 + sin(m.y * 0.7)), sin(m.y * 1.1 - t * 2.3 + sin(m.x * 0.6))) * 0.06 * (1.0 - espuma);
	nw = normalize(nw);
	vec3 n_view = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(n_view, VIEW), 0.0, 1.0), 4.0);
	col = mix(col, cor_ceu, fres * 0.6 * (1.0 - espuma));
	// brilho do sol "falso" vindo do alto da tela (a câmera olha de cima, o sol de verdade não reflete nela)
	vec3 sol_v = normalize((VIEW_MATRIX * vec4(normalize(vec3(0.2, 0.55, -1.0)), 0.0)).xyz);
	float glint = pow(max(dot(reflect(-VIEW, n_view), sol_v), 0.0), 90.0) * brilho * (1.0 - espuma);
	EMISSION = vec3(1.0, 0.95, 0.85) * glint * 1.5;
	ALBEDO = col;
	ROUGHNESS = mix(0.14, 0.6, espuma);
	METALLIC = 0.1;
	NORMAL = n_view;
}
