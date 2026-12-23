shader_type spatial;
render_mode unshaded, shadows_disabled;
// L'écran de la salle des souvenirs. Les ombres chinoises sont peintes dans l'image : elles
// ne peuvent pas dépasser du cadre.
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(0.95, 0.92, 0.86);
uniform float has_picture = 0.0;
uniform float jump = 0.0;
// Le lapin : où il est (en unités d'écran, le centre au milieu), et l'angle de ses oreilles.
uniform vec2 rabbit = vec2(0.0, -3.0);
uniform vec2 ears = vec2(0.25, -0.25);

float oval(vec2 p, vec2 at, vec2 size, float turn) {
	vec2 q = p - at;
	q = vec2(q.x * cos(turn) + q.y * sin(turn), -q.x * sin(turn) + q.y * cos(turn));
	return length(q / size) - 1.0;
}

void fragment() {
	vec3 color = mix(vec3(1.0), texture(picture, UV + vec2(0.0, jump)).rgb, has_picture);
	vec2 p = (UV - 0.5) * vec2(3.15, -2.07) - rabbit;
	float shape = min(oval(p, vec2(0.0), vec2(0.25, 0.21), 0.0), oval(p, vec2(0.17, -0.05), vec2(0.13, 0.1), 0.0));
	shape = min(shape, oval(p, vec2(-0.2, -0.6), vec2(0.37, 0.52), 0.0));
	shape = min(shape, oval(p, vec2(0.16, -0.42), vec2(0.2, 0.075), 0.5));
	shape = min(shape, oval(p, vec2(-0.07 - 0.25 * sin(ears.x), 0.14 + 0.25 * cos(ears.x)), vec2(0.075, 0.27), ears.x));
	shape = min(shape, oval(p, vec2(0.05 - 0.25 * sin(ears.y), 0.14 + 0.25 * cos(ears.y)), vec2(0.075, 0.27), ears.y));
	float eye = oval(p, vec2(0.08, 0.04), vec2(0.03, 0.035), 0.0);
	float shade = smoothstep(0.1, -0.06, shape) * smoothstep(-0.4, 0.4, eye);
	color *= 1.0 - 0.86 * shade;
	// Des poussières et une rayure, comme sur un vieux film.
	float tick = floor(TIME * 12.0);
	vec2 dust = vec2(fract(sin(tick * 12.9) * 4375.5), fract(sin(tick * 78.2) * 2437.1));
	color *= 1.0 - 0.6 * smoothstep(0.012, 0.004, length((UV - dust) * vec2(1.5, 1.0))) * has_picture;
	color *= 1.0 + 0.12 * step(abs(UV.x - fract(floor(TIME * 3.0) * 0.377)), 0.0012) * has_picture;
	ALBEDO = color * tint;
}
