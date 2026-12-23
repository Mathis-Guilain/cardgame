shader_type spatial;
// Le plateau de la roue des règles : un vieux cadran gravé, cinq parts, un liseré doré.
// La part de la règle en cours est éclairée, la suivante se met à luire un tour avant.
uniform int lit = -1;
uniform int next = -1;
uniform float beat = 0.0;
uniform vec3 paper : source_color = vec3(0.80, 0.72, 0.56);
uniform vec3 dim : source_color = vec3(0.36, 0.30, 0.25);
uniform vec3 ink : source_color = vec3(0.13, 0.09, 0.08);
uniform vec3 gold : source_color = vec3(0.72, 0.52, 0.22);
uniform vec3 alarm : source_color = vec3(0.70, 0.26, 0.14);
const float SLICE = 6.2831853 / 5.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float line(float d, float w) {
	float soft = max(fwidth(d), 0.001);
	return 1.0 - smoothstep(w, w + soft, abs(d));
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	// La part 0 est centrée vers le joueur (bas de l'image), puis on tourne.
	float turn = atan(p.x, p.y);
	float slot = turn / SLICE + 0.5;
	int part = int(mod(floor(slot), 5.0));
	float edge = (0.5 - abs(fract(slot) - 0.5)) * SLICE * r;
	float grain = noise(p * 24.0) * 0.6 + noise(p * 70.0) * 0.4;
	float on = part == lit ? 1.0 : 0.0;
	float soon = part == next ? 0.35 + 0.65 * beat : 0.0;
	vec3 color = mix(dim, paper, on) * (0.86 + 0.24 * grain);
	color = mix(color, alarm, soon * 0.75);
	// Des hachures de graveur dans les parts éteintes.
	float hatch = line(sin((p.x + p.y) * 95.0 + 2.0 * grain), 0.18) * (1.0 - on) * 0.3;
	color = mix(color, ink, hatch * step(r, 0.86));
	color = mix(color, ink, line(edge, 0.009) * step(r, 0.88));
	color = mix(color, ink, max(line(r - 0.875, 0.008), line(r - 0.33, 0.01)));
	// Le bord : des graduations sur un anneau doré.
	float ring = smoothstep(0.885, 0.895, r);
	float tick = line((fract(turn / 6.2831853 * 60.0) - 0.5) * 0.1, 0.006);
	color = mix(color, mix(gold * (0.75 + 0.4 * grain), ink, tick * 0.8), ring);
	ALBEDO = color;
	METALLIC = ring * 0.4;
	ROUGHNESS = mix(0.85, 0.42, ring);
	EMISSION = paper * on * 0.16 * (1.0 - ring) + alarm * soon * 0.35 * (1.0 - ring);
	if (r > 1.0) { discard; }
}
