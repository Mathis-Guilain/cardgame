shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, shadows_disabled;
// Carte améliorée : le dessin s'enrichit avec le niveau (1 à 4). 1 : un liseré doré et deux
// étincelles ; 2 : des rayons ; 3 : des coins ouvragés et un reflet qui passe ; 4 : un voile
// arc-en-ciel.
uniform float tier = 1.0;
uniform float dim = 1.0;
uniform vec2 size = vec2(0.57, 0.39);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// Une étincelle à quatre branches.
float spark(vec2 p, vec2 at, float big, float beat) {
	vec2 d = abs(p - at) / big;
	float star = max(0.0, 1.0 - (d.x + d.y) - 5.0 * sqrt(d.x * d.y));
	return smoothstep(0.0, 0.35, star) * (0.55 + 0.45 * sin(TIME * 1.7 + beat));
}

void fragment() {
	vec2 p = UV * size;
	vec2 edge2 = min(p, size - p);
	float edge = min(edge2.x, edge2.y);
	vec3 gold = mix(vec3(0.68, 0.36, 0.05), vec3(1.0, 0.78, 0.25), 0.5 + 0.5 * sin((p.x + p.y) * 28.0));
	vec3 color = gold;
	float alpha = 0.0;
	// Le liseré, plus large à chaque niveau.
	float wide = 0.012 + 0.004 * min(tier, 3.0);
	alpha = max(alpha, 1.0 - smoothstep(wide - 0.002, wide, edge));
	// Un trait brun borde la dorure.
	color = mix(color, vec3(0.32, 0.14, 0.04), smoothstep(wide - 0.005, wide - 0.003, edge) * step(edge, wide));
	if (tier > 2.5) { // un second filet et des coins
		float line = abs(edge - wide - 0.007);
		alpha = max(alpha, 0.85 * (1.0 - smoothstep(0.0015, 0.003, line)));
		float corner = length(edge2 - vec2(wide));
		alpha = max(alpha, 1.0 - smoothstep(0.045, 0.048, corner));
		float petal = abs(corner - 0.030);
		color = mix(color, vec3(0.45, 0.2, 0.08), (1.0 - smoothstep(0.002, 0.004, petal)) * step(corner, 0.048));
	}
	if (tier > 1.5 && alpha < 0.99) { // des rayons qui partent du bas
		vec2 from = p - vec2(size.x * 0.5, size.y * 1.05);
		float angle = atan(from.x, -from.y);
		float ray = smoothstep(0.35, 0.8, sin(angle * 14.0 + 0.25 * sin(TIME * 0.5)));
		float far = smoothstep(size.y * 0.55, size.y * 1.15, length(from));
		alpha = max(alpha, ray * far * (0.34 + 0.09 * min(tier, 4.0)));
	}
	float shine = spark(p, vec2(0.075, 0.075), 0.05, 0.0) + spark(p, vec2(size.x - 0.07, 0.11), 0.038, 2.1);
	if (tier > 1.5) { shine += spark(p, vec2(size.x - 0.13, 0.055), 0.03, 4.0) + spark(p, vec2(0.055, size.y - 0.1), 0.034, 1.0); }
	if (tier > 2.5) { shine += spark(p, vec2(size.x - 0.06, size.y - 0.08), 0.045, 3.1) + spark(p, vec2(size.x * 0.5, 0.05), 0.036, 5.2); }
	if (tier > 3.5) { // le voile arc-en-ciel
		vec3 rainbow = 0.5 + 0.5 * cos(6.2831 * (p.x * 1.4 + p.y * 0.9 + TIME * 0.06) + vec3(0.0, 2.1, 4.2));
		float veil = 0.16 * (1.0 - alpha);
		color = mix(color, rainbow, veil / max(alpha + veil, 0.001));
		alpha += veil;
	}
	if (tier > 2.5) { // le reflet qui traverse
		float sweep = fract(TIME * 0.17) * 2.6 - 0.6;
		float band = 1.0 - smoothstep(0.0, 0.07, abs((p.x + p.y * 0.6) / size.x - sweep));
		color = mix(color, vec3(1.0, 0.98, 0.88), band * 0.7);
		alpha = max(alpha, band * 0.4);
	}
	shine = clamp(shine, 0.0, 1.0);
	color = mix(color, vec3(1.0, 0.98, 0.85), shine);
	ALBEDO = color * dim;
	ALPHA = clamp(max(alpha, shine), 0.0, 1.0);
}
