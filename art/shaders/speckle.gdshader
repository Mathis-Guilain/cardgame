shader_type spatial;
// Une matière irrégulière : béton, herbe, tissu, terre. Deux couleurs mélangées par du bruit.
uniform vec3 base : source_color = vec3(0.4);
uniform vec3 other : source_color = vec3(0.3);
uniform float size = 3.0;
uniform float fine = 40.0;
uniform float roughness = 0.95;
varying vec3 spot;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() { spot = VERTEX; }
void fragment() {
	float patches = noise(spot * size) * 0.65 + noise(spot * size * 2.7) * 0.35;
	float grain = noise(spot * fine);
	ALBEDO = mix(base, other, smoothstep(0.25, 0.75, patches)) * mix(0.8, 1.12, grain);
	ROUGHNESS = roughness;
	SPECULAR = 0.2;
}
