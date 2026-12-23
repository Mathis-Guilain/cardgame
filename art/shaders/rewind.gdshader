shader_type canvas_item;
// Le film qu'on rembobine : des lignes qui défilent, des rayures, et un éclair entre deux
// salles (`flash`).
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
void fragment() {
	vec2 uv = SCREEN_UV;
	float line = floor(uv.y * 190.0);
	float band = smoothstep(0.93, 1.0, sin(uv.y * 7.0 - TIME * 13.0)) + smoothstep(0.97, 1.0, sin(uv.y * 17.0 - TIME * 21.0));
	uv.x += strength * (0.03 * band * (hash(vec2(line, floor(TIME * 30.0))) - 0.5) + 0.0015 * sin(line + TIME * 40.0));
	vec3 color = texture(screen, uv).rgb;
	float gray = dot(color, vec3(0.3, 0.59, 0.11));
	color = mix(color, vec3(gray) * vec3(1.08, 0.98, 0.8), strength * 0.45);
	color += strength * band * 0.22 * hash(vec2(line, floor(TIME * 24.0)));
	float scratch = step(0.9965, hash(vec2(floor(uv.x * 420.0), floor(TIME * 12.0))));
	color += strength * scratch * 0.22;
	COLOR = vec4(mix(color, vec3(1.0, 0.97, 0.9), flash), 1.0);
}
