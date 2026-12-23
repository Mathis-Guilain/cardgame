shader_type spatial;
// Une matière irrégulière (béton, herbe, tissu, terre, neige…) : deux couleurs mélangées en
// grandes taches, et le détail d'une photo projetée sur les trois axes. Les dimensions sont
// en mètres, quelle que soit l'échelle de la forme.
uniform vec3 base : source_color = vec3(0.4);
uniform vec3 other : source_color = vec3(0.3);
uniform float size = 3.0;
uniform float tile = 1.0; // répétitions par mètre
uniform float relief = 1.0;
uniform float roughness = 0.95;
uniform float shine = 0.2;
uniform float grime = 0.2;
uniform sampler2D detail : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 spot;
varying vec3 facing;

float hash(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	spot = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	facing = NORMAL;
}
void fragment() {
	vec3 w = pow(abs(normalize(facing)), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 p = spot * tile;
	vec3 photo = texture(detail, vec2(p.z, -p.y)).rgb * w.x + texture(detail, p.xz).rgb * w.y + texture(detail, vec2(p.x, -p.y)).rgb * w.z;
	float patches = noise(spot * size) * 0.65 + noise(spot * size * 2.7) * 0.35;
	float dirt = noise(spot * 1.7 + 11.0) * 0.6 + noise(spot * 5.3) * 0.4;
	vec3 color = mix(base, other, smoothstep(0.25, 0.75, patches)) * photo * 1.35;
	ALBEDO = color * mix(1.0, 1.0 - grime, smoothstep(0.45, 0.8, dirt));
	vec3 nx = texture(bumps, vec2(p.z, -p.y)).rgb * 2.0 - 1.0;
	vec3 ny = texture(bumps, p.xz).rgb * 2.0 - 1.0;
	vec3 nz = texture(bumps, vec2(p.x, -p.y)).rgb * 2.0 - 1.0;
	vec3 push = vec3(0.0, nx.y, nx.x) * w.x + vec3(ny.x, 0.0, -ny.y) * w.y + vec3(nz.x, nz.y, 0.0) * w.z;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(normalize(MODEL_NORMAL_MATRIX * push + vec3(0.00001)) * length(push), 0.0)).xyz * relief);
	ROUGHNESS = clamp(roughness - (photo.g - 0.72) * 0.35, 0.05, 1.0);
	SPECULAR = shine;
}
