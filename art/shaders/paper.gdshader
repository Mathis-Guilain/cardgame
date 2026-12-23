shader_type canvas_item;
// Une vieille affiche : papier jauni, bords déchirés, taches, plis, et un filet d'encre
// imprimé tout autour. Dessiné sur un simple rectangle (voir PaperPanel).
uniform vec2 size = vec2(400.0, 500.0);
uniform float seed = 0.0;
uniform float torn = 5.0;      // de combien de pixels le bord est déchiré
uniform float rules = 1.0;     // le filet imprimé (0 : aucun)
uniform vec3 paper : source_color = vec3(0.80, 0.72, 0.56);
uniform vec3 stain : source_color = vec3(0.47, 0.34, 0.20);
uniform vec3 ink : source_color = vec3(0.13, 0.09, 0.08);

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * size;
	vec2 q = p + vec2(seed * 71.3, seed * 37.1);
	float border = min(min(p.x, size.x - p.x), min(p.y, size.y - p.y));
	float ragged = border - torn * (0.75 * noise(q * 0.035) + 0.35 * noise(q * 0.22));
	float shape = smoothstep(0.0, 1.4, ragged);
	float fibre = noise(q * vec2(0.9, 0.12)) * 0.5 + noise(q * vec2(0.15, 1.1)) * 0.5;
	float cloud = noise(q * 0.008) * 0.6 + noise(q * 0.027) * 0.4;
	vec3 color = paper * (0.93 + 0.1 * fibre);
	color = mix(color, stain, smoothstep(0.52, 0.95, cloud) * 0.38);
	color = mix(color, stain, (1.0 - smoothstep(0.0, 34.0, ragged)) * 0.5);
	color = mix(color, stain * 0.6, (1.0 - smoothstep(0.0, 4.0, ragged)) * 0.55);
	// Pliée en quatre, il y a longtemps.
	vec2 fold = abs(p - size * vec2(0.5, 0.48) - vec2(1.5 * noise(q.yx * 0.02), 1.5 * noise(q * 0.02)));
	float crease = max(1.0 - smoothstep(0.0, 1.6, fold.x), 1.0 - smoothstep(0.0, 1.6, fold.y)) * smoothstep(0.35, 0.6, noise(q * 0.06));
	color = mix(color, paper * 1.12, crease * 0.35 * rules);
	// Le filet : un trait épais, un trait fin, avec de l'encre qui manque.
	float wobble = border + 0.8 * noise(q * 0.05);
	float thick = 1.0 - smoothstep(1.1, 2.0, abs(wobble - 17.0));
	float thin = 1.0 - smoothstep(0.35, 1.1, abs(wobble - 22.5));
	float missing = smoothstep(0.24, 0.5, noise(q * 0.45) * 0.55 + noise(q * 0.09) * 0.45);
	color = mix(color, ink, max(thick, thin) * missing * 0.88 * rules);
	COLOR = vec4(color, shape * COLOR.a);
}
