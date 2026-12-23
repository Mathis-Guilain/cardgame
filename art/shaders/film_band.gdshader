shader_type spatial;
render_mode depth_draw_never;
// Le ruban de film incrusté dans le tapis, entre les deux rangées de cartes : ses flèches
// montrent de quel côté le disque pousse. Éteint, il se devine ; il s'allume un tour avant de
// tourner, puis il défile.
uniform vec2 size = vec2(3.6, 0.2);
uniform float shift = 0.0;
uniform float lit : hint_range(0.0, 1.0) = 0.0;
uniform vec3 film : source_color = vec3(0.075, 0.055, 0.06);
uniform vec3 worn : source_color = vec3(0.34, 0.27, 0.20);
uniform vec3 lamp : source_color = vec3(1.0, 0.70, 0.30);

float bar(float d, float w) {
	float soft = max(fwidth(d), 0.001);
	return 1.0 - smoothstep(w - soft, w + soft, d);
}
void fragment() {
	vec2 p = (UV - 0.5) * size;
	float x = p.x - shift;
	float up = abs(p.y);
	// Les perforations, au bord.
	float hole = max(abs(fract(x / 0.075) - 0.5) * 0.075 - 0.018, abs(up - size.y * 0.41) - 0.009);
	float holes = bar(hole, 0.0);
	// Une image, une flèche.
	float cell = 0.45;
	float in_cell = (fract(x / cell) - 0.5) * cell;
	float frame = bar(abs(abs(in_cell) - cell * 0.5), 0.004) * step(up, size.y * 0.34);
	float arrow = bar(abs(in_cell + up * 0.75 - 0.03), 0.017) * step(up, size.y * 0.27);
	vec3 color = mix(film, worn, max(holes * 0.8, frame * 0.5));
	color = mix(color, mix(worn, lamp, lit), arrow);
	ALBEDO = color;
	EMISSION = lamp * lit * (arrow * 1.1 + holes * 0.18);
	ROUGHNESS = 0.45;
	ALPHA = smoothstep(0.0, 0.25, size.x * 0.5 - abs(p.x)) * 0.94;
}
