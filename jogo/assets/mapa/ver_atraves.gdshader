shader_type spatial;
// Terreno do mapa aberto.
// "Ver através": o que fica entre a câmera e o herói (e acima da cintura dele) some num círculo com borda
// pontilhada, pra o herói nunca sumir atrás de paredes, rochas, árvores ou da torre do farol. O lado de dentro
// dos blocos recortados aparece escuro (não fica "oco").
// Vento: blocos com balanço (INSTANCE_CUSTOM.r > 0) balançam mais em cima do que embaixo (grama, folhas, juncos).
// Só a face de fora de cada bloco: desenhar as duas faces fazia a face de baixo (escura) das tábuas e enfeites
// brigar com o chão no mesmo plano e a textura ficava piscando.
render_mode cull_back;

uniform vec3 alvo = vec3(0.0); // posição do herói
uniform float ativo = 1.0;
uniform float raio = 3.4;      // metros em volta da linha câmera → herói
uniform float roughness_base = 0.92;
uniform float vento = 1.0;

varying vec3 v_world;
varying vec3 v_loc; // posição dentro do bloco (0..tamanho em metros)
varying vec3 v_tam;
varying vec3 v_nl;
uniform float quina = 0.18; // força do escurecido nas quinas (0 desliga)

void vertex() {
	v_tam = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	v_loc = (VERTEX + 0.5) * v_tam;
	v_nl = abs(NORMAL);
	float s = INSTANCE_CUSTOM.r;
	if (s > 0.0) {
		vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float k = (VERTEX.y + 0.5) * s * vento;
		float sx = length(MODEL_MATRIX[0].xyz);
		float sz = length(MODEL_MATRIX[2].xyz);
		float wave = sin(TIME * 1.6 + o.x * 0.31 + o.z * 0.17) + 0.4 * sin(TIME * 3.7 + o.x * 1.3);
		VERTEX.x += wave * k / max(sx, 0.01);
		VERTEX.z += 0.5 * cos(TIME * 1.3 + o.z * 0.29) * k / max(sz, 0.01);
	}
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = FRONT_FACING ? COLOR.rgb : COLOR.rgb * 0.55;
	ROUGHNESS = roughness_base;
	if (quina > 0.0) {
		vec3 d = min(v_loc, v_tam - v_loc);           // distância até as bordas em cada eixo
		d = mix(d, vec3(99.0), step(0.5, v_nl));       // ignora o eixo da face
		float borda = min(d.x, min(d.y, d.z));
		float largura = clamp(min(v_tam.x, min(v_tam.y, v_tam.z)) * 0.18, 0.02, 0.12);
		float k = 1.0 - quina * (1.0 - smoothstep(0.0, largura, borda));
		// faces de lado escurecem perto do pé do bloco (AO de contato barato)
		float lado = 1.0 - v_nl.y;
		k *= mix(1.0, mix(0.72, 1.0, smoothstep(0.0, 0.7, v_loc.y)), lado * step(0.3, v_tam.y));
		ALBEDO *= k;
	}
	if (ativo > 0.5) {
		vec3 heroi = alvo + vec3(0.0, 0.9, 0.0);
		if (v_world.y > heroi.y - 0.1) {
			vec3 c = CAMERA_POSITION_WORLD;
			vec3 d = heroi - c;
			float t = dot(v_world - c, d) / dot(d, d);
			if (t > 0.0 && t < 0.97) {
				float dist = length(v_world - (c + d * t));
				float r = raio * clamp(t * 1.15, 0.35, 1.0);
				if (dist < r * 0.7) {
					discard;
				} else if (dist < r) {
					// borda pontilhada que vai fechando (translúcido sem ordenar transparência)
					vec2 f = floor(FRAGCOORD.xy);
					float edge = (dist - r * 0.7) / (r * 0.3);
					if (mod(f.x + f.y, 2.0) < 1.0 || (edge < 0.4 && mod(f.y, 2.0) < 1.0)) discard;
				}
			}
		}
	}
}
