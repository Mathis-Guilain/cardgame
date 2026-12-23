shader_type spatial;
render_mode specular_disabled;
// Un personnage dessiné : trois tons en aplat (ombre, couleur, lumière) au lieu d'un dégradé,
// et un trait plus sombre là où la surface tourne. Le contour noir est dans drawn_ink.
#include "res://art/shaders/alive.gdshaderinc"
uniform vec3 paint = vec3(1.0);        // couleur (linéaire)
uniform bool painted_vertices = false; // la couleur vient de la sculpture
uniform vec3 emission = vec3(0.0);
uniform float glow = 0.0;
uniform float gloss = 0.0;             // un reflet net : métal, coquille, œil
uniform float pen = 0.0;               // le trait dans les courbes

void vertex() {
	if (painted_vertices) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	}
	live(VERTEX, NORMAL, 0.0);
}

void fragment() {
	vec3 color = painted_vertices ? paint * COLOR.rgb : paint;
	color = color * 0.97 + vec3(0.012, 0.011, 0.014); // le noir ne se confond pas avec l'encre
	float facing = dot(normalize(NORMAL), VIEW);
	ALBEDO = color * mix(1.0, smoothstep(0.14, 0.26, facing) * 0.75 + 0.25, pen);
	ROUGHNESS = 1.0;
	EMISSION = emission * glow;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float tone = 0.5 * smoothstep(0.02, 0.07, facing) + 0.4 * smoothstep(0.46, 0.51, facing);
	DIFFUSE_LIGHT += tone * ATTENUATION * LIGHT_COLOR / PI;
	float shine = dot(NORMAL, normalize(LIGHT + VIEW));
	SPECULAR_LIGHT += smoothstep(0.955, 0.965, shine) * gloss * ATTENUATION * LIGHT_COLOR / PI * 0.35;
}
