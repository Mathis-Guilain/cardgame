shader_type spatial;
// Des planches de bois : la couleur change d'une planche à l'autre, avec des veines.
uniform vec3 base : source_color = vec3(0.4, 0.25, 0.15);
uniform float plank = 0.4;
uniform bool along_z = false;
uniform bool upright = false; // planches d'un mur : on regarde la hauteur
uniform float shine = 0.35;
varying vec3 spot;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { spot = VERTEX; }
void fragment() {
	float across = upright ? spot.y : (along_z ? spot.x : spot.z);
	float along = along_z ? spot.z : spot.x;
	if (!upright) { across += spot.y * 0.7; }
	float row = floor(across / plank);
	float inside = fract(across / plank);
	along += hash(vec2(row, 3.0)) * 9.0;
	float veins = noise(vec2(along * 1.6, across * 26.0 / max(plank, 0.2) * 0.4)) * 0.6 + noise(vec2(along * 5.0, across * 90.0)) * 0.4;
	float knot = smoothstep(0.75, 0.95, noise(vec2(along * 1.3 + 7.0, across * 3.0 + row * 5.0)));
	float gap = smoothstep(0.0, 0.035, inside) * smoothstep(0.0, 0.035, 1.0 - inside);
	vec3 color = base * mix(0.68, 1.2, veins) * mix(0.82, 1.14, hash(vec2(row, 1.0)));
	color = mix(color, base * 0.45, knot * 0.55);
	ALBEDO = color * mix(0.3, 1.0, gap);
	ROUGHNESS = mix(0.9, 1.0 - shine, gap * veins + 0.2);
	SPECULAR = 0.35;
}
