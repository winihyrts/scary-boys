shader_type spatial;
// Mar da ilha: cor ondulando devagar, brilho nas cristas e reflexo mexendo (sem precisar de malha subdividida).
uniform vec3 raso = vec3(0.17, 0.44, 0.55);
uniform vec3 fundo = vec3(0.09, 0.28, 0.4);

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 w = v_world;
	float a = sin(w.x * 0.21 + TIME * 0.8) * sin(w.z * 0.17 - TIME * 0.6);
	float b = sin((w.x + w.z) * 0.7 + TIME * 1.5) * sin((w.x - w.z) * 0.53 - TIME * 1.1);
	float k = a * 0.5 + 0.5;
	vec3 col = mix(fundo, raso, k * 0.55 + 0.25);
	col += vec3(0.08, 0.1, 0.1) * smoothstep(0.7, 1.0, b);
	ALBEDO = col;
	ROUGHNESS = 0.16;
	METALLIC = 0.12;
	vec3 nw = normalize(vec3(cos(w.x * 0.21 + TIME * 0.8) * 0.12 + b * 0.05, 1.0, cos(w.z * 0.17 - TIME * 0.6) * 0.12));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
