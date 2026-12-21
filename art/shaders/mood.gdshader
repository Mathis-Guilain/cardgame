shader_type canvas_item;
// Posé sur tout l'écran : bords plus sombres et léger grain de vieux film.
uniform float darkness = 0.42;
uniform vec3 tint : source_color = vec3(0.02, 0.01, 0.03);
void fragment() {
	vec2 from_center = (UV - 0.5) * vec2(1.05, 1.0);
	float edge = smoothstep(0.38, 0.8, length(from_center));
	float grain = fract(sin(dot(floor(FRAGCOORD.xy / 2.0) + floor(TIME * 14.0), vec2(12.9898, 78.233))) * 43758.5453);
	COLOR = vec4(tint + grain * 0.12, edge * darkness + 0.025);
}
