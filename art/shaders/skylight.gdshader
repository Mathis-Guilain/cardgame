shader_type spatial;
render_mode unshaded, shadows_disabled;
// La lucarne du grenier : la nuit, la lune, quelques flocons, et le bonhomme de neige qui
// monte regarder. Tout est peint dans la vitre : rien ne peut en déborder.
uniform float peek : hint_range(0.0, 1.0) = 0.0; // 0 : personne, 1 : il regarde
uniform float look = 0.0;                        // de quel côté vont ses yeux (-1 à 1)

float blob(vec2 p, vec2 at, vec2 size) { return smoothstep(0.03, -0.03, length((p - at) / size) - 1.0); }
float block(vec2 p, vec2 at, vec2 half_size) { vec2 d = abs(p - at) - half_size; return smoothstep(0.012, -0.012, max(d.x, d.y)); }

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	if (length(p) > 1.0) discard;
	vec3 color = mix(vec3(0.16, 0.24, 0.42), vec3(0.035, 0.06, 0.15), smoothstep(-0.8, 0.9, p.y));
	float moon = length(p - vec2(0.42, 0.42));
	color += vec3(0.5, 0.5, 0.4) * exp(-moon * 4.0) * 0.6;
	color = mix(color, vec3(1.0, 0.95, 0.78), smoothstep(0.25, 0.235, moon));
	for (int i = 0; i < 9; i++) {
		float k = float(i);
		vec2 star = vec2(fract(k * 0.618) * 1.8 - 0.9, fract(k * 0.377 + 0.3) * 1.1 - 0.1);
		color += vec3(0.7, 0.75, 0.9) * smoothstep(0.022, 0.0, length(p - star)) * (0.5 + 0.5 * sin(TIME * 1.5 + k * 2.0));
	}
	// Le bonhomme de neige, avec son haut-de-forme.
	vec2 q = p - vec2(-0.12, mix(-1.95, -0.34, peek));
	q.x += 0.03 * sin(TIME * 1.1) * peek;
	vec3 snow = mix(vec3(0.34, 0.42, 0.6), vec3(0.78, 0.84, 0.95), smoothstep(-0.35, 0.35, q.x * 0.6 + q.y * 0.6));
	color = mix(color, snow, blob(q, vec2(0.0, -0.72), vec2(0.66, 0.5)));
	color = mix(color, vec3(0.6, 0.13, 0.14), block(q, vec2(0.0, -0.36), vec2(0.33, 0.07)));
	color = mix(color, snow, blob(q, vec2(0.0), vec2(0.41, 0.39)));
	vec3 felt = vec3(0.03, 0.03, 0.05);
	color = mix(color, felt, block(q, vec2(0.0, 0.31), vec2(0.45, 0.04)));
	color = mix(color, felt, block(q, vec2(0.0, 0.5), vec2(0.28, 0.2)));
	color = mix(color, vec3(0.5, 0.1, 0.12), block(q, vec2(0.0, 0.38), vec2(0.283, 0.04)));
	float open = step(0.09, fract(TIME * 0.23));
	for (float side = -1.0; side < 2.0; side += 2.0) {
		color = mix(color, felt, blob(q, vec2(side * 0.15, 0.07), vec2(0.06, 0.07 * open + 0.008)));
		color = mix(color, vec3(1.0, 0.9, 0.55), blob(q, vec2(side * 0.15 + look * 0.022, 0.08), vec2(0.02)) * open);
	}
	float nose = smoothstep(0.02, -0.02, abs(q.y + 0.05) - 0.055 * (1.0 - clamp((q.x + 0.02) / 0.34, 0.0, 1.0))) * step(-0.02, q.x) * step(q.x, 0.32);
	color = mix(color, vec3(0.88, 0.42, 0.12), nose);
	for (int i = 0; i < 5; i++) {
		float k = float(i) - 2.0;
		color = mix(color, felt, blob(q, vec2(k * 0.065, -0.21 + 0.012 * k * k), vec2(0.022)));
	}
	// Un peu de neige qui tombe, et le givre au bord.
	for (int i = 0; i < 12; i++) {
		float k = float(i);
		vec2 flake = vec2(fract(k * 0.733) * 2.0 - 1.0 + 0.06 * sin(TIME + k), 1.0 - 2.0 * fract(TIME * (0.05 + 0.02 * fract(k * 0.37)) + k * 0.281));
		color = mix(color, vec3(0.85, 0.9, 1.0), smoothstep(0.024, 0.008, length(p - flake)) * 0.8);
	}
	color = mix(color, vec3(0.62, 0.72, 0.88), smoothstep(0.8, 1.0, length(p)) * 0.55);
	ALBEDO = pow(color, vec3(1.6));
}
