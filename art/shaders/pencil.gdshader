shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, fog_disabled;
// Un trait de crayon (ou une touche de couleur) de la zone 7. COLOR : la teinte, et dans
// l'alpha l'ordre du trait. UV.x : le long du trait, UV.y : en travers. UV2.x : 1 = couleur.
uniform float drawn : hint_range(0.0, 1.0) = 1.0; // 0 : page blanche, 1 : tout est dessiné
varying vec3 place;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	// Le trait tremble un peu, quatre fois par seconde, comme un dessin animé fait à la main.
	float tick = floor(TIME * 4.0);
	vec3 shift = vec3(hash(VERTEX.xy * 3.1 + tick), hash(VERTEX.yz * 2.7 + tick), 0.5) - 0.5;
	VERTEX += shift * 0.022 * (1.0 - UV2.x);
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float reveal = drawn * 1.12 - COLOR.a - UV.x * 0.1 * (1.0 - UV2.x);
	float shown = smoothstep(0.0, mix(0.01, 0.15, UV2.x), reveal);
	float grain = noise(place.xy * 34.0 + place.z * 19.0);
	float line = (1.0 - pow(abs(UV.y * 2.0 - 1.0), 3.0)) * smoothstep(0.12, 0.5, grain);
	float wash = (0.55 + 0.45 * noise(place.xy * 2.3 + place.z)) * smoothstep(0.0, 0.16, min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y)) + 0.07 * (noise(place.xy * 6.0) - 0.5));
	float far = 1.0 - 0.72 * smoothstep(9.0, 27.0, -VERTEX.z);
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ALPHA = clamp(mix(line * 0.95, wash * 0.3, UV2.x) * shown * far, 0.0, 1.0);
}
