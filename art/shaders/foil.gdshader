shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, shadows_disabled;
// Carte améliorée : un encadrement gravé autour du dessin, à la même encre que le reste de la
// carte, un peu plus ouvragé à chaque amélioration (`tier`, 1 à 4). En bas, une languette de
// papier garde le compte : quatre encoches, une remplie par amélioration (`marks`, 0 à 4).
uniform float tier = 1.0;
uniform float marks = 0.0;
uniform float dim = 1.0;
uniform vec2 size = vec2(0.57, 0.39);
uniform vec3 paper : source_color = vec3(0.84, 0.74, 0.53);
uniform vec3 ink : source_color = vec3(0.25, 0.15, 0.1);

// 1 sur un trait d'épaisseur `wide` centré en 0, 0 ailleurs.
float line(float d, float wide) { return 1.0 - smoothstep(wide * 0.5 - 0.0006, wide * 0.5 + 0.0006, abs(d)); }

void fragment() {
	vec2 p = UV * size;
	vec2 e = min(p, size - p);
	float edge = min(e.x, e.y);
	float wide = 0.011 + 0.0045 * min(tier, 4.0); // largeur de la bande de papier
	float alpha = 1.0 - smoothstep(wide - 0.0006, wide + 0.0006, edge);
	float drawn = max(line(edge - wide + 0.0015, 0.003), line(edge - 0.0035, 0.002));
	if (tier > 1.5) { // de petites hachures dans la bande
		float along = e.x < e.y ? p.y : p.x;
		float hatch = line(abs(fract(along / 0.0085) - 0.5) * 0.0085, 0.0022);
		drawn = max(drawn, 0.55 * hatch * step(0.006, edge) * step(edge, wide - 0.004));
	}
	if (tier > 2.5) { // un second filet, dans le dessin
		float inner = line(edge - wide - 0.006, 0.0018);
		alpha = max(alpha, inner * 0.85);
		drawn = max(drawn, inner);
	}
	float reach = tier > 3.5 ? 0.062 : (tier > 1.5 ? 0.036 : 0.0); // des coins en éventail
	float corner = length(e);
	if (corner < reach) {
		float fan = line(abs(fract(atan(e.y, e.x) / 0.2618) - 0.5) * 0.2618 * corner, 0.0022);
		alpha = 1.0;
		drawn = max(line(corner - reach + 0.0025, 0.003), fan * 0.7 * step(reach * 0.45, corner));
		drawn = max(drawn, line(corner - reach * 0.45, 0.002));
	}
	// La languette et ses quatre encoches.
	vec2 q = p - vec2(size.x * 0.5, size.y - 0.017);
	vec2 half_tab = vec2(0.062, 0.02);
	vec2 out_tab = abs(q) - half_tab;
	float tab = max(out_tab.x + max(out_tab.y, -0.008) * 0.6, out_tab.y);
	if (tab < 0.0) {
		alpha = 1.0;
		drawn = line(tab + 0.0015, 0.0025);
		for (int i = 0; i < 4; i++) {
			vec2 n = q - vec2((float(i) - 1.5) * 0.024, 0.0);
			float notch = abs(n.x) / 0.0075 + abs(n.y) / 0.0125; // un losange
			float full = step(float(i) + 0.5, marks);
			drawn = max(drawn, mix(line((notch - 0.85) * 0.006, 0.0014) * 0.55, 1.0 - smoothstep(0.92, 1.08, notch), full));
		}
	}
	ALBEDO = mix(paper, ink, clamp(drawn, 0.0, 1.0)) * dim;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
