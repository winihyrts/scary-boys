shader_type canvas_item;
// Vinheta do clima sombrio (cantos escuros) + pulso vermelho com pouca vida + grão de filme.
uniform float forca : hint_range(0.0, 1.5) = 0.75;
uniform float perigo : hint_range(0.0, 1.0) = 0.0; // 0 = vida cheia, 1 = quase morto
uniform float escuro : hint_range(0.0, 1.0) = 0.0; // escuridão do Coveiro
uniform float tempo = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 uv = SCREEN_UV - 0.5;
	uv.x *= 1.6;
	float d = length(uv);
	float v = smoothstep(0.35, 1.05, d) * forca;
	float pulse = perigo * (0.55 + 0.45 * sin(tempo * 6.0));
	float red = smoothstep(0.25, 0.95, d) * pulse;
	float dark = smoothstep(0.08, 0.6, d) * escuro;
	float grain = (hash(SCREEN_UV * 900.0 + tempo) - 0.5) * 0.035;
	vec3 col = mix(vec3(0.0), vec3(0.55, 0.0, 0.02), clamp(red / max(v + red + dark, 0.001), 0.0, 1.0));
	COLOR = vec4(col, clamp(v + red + dark * 0.95 + grain, 0.0, 0.97));
}
