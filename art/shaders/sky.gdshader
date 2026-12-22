shader_type sky;
// Le ciel de la zone 1. day = 1 : plein jour avec des nuages ; day = 0 : crépuscule étoilé.
uniform float day : hint_range(0.0, 1.0) = 1.0;
uniform vec3 day_low : source_color = vec3(0.86, 0.94, 0.97);
uniform vec3 day_high : source_color = vec3(0.32, 0.62, 0.9);
uniform vec3 night_low : source_color = vec3(0.52, 0.26, 0.42);
uniform vec3 night_high : source_color = vec3(0.1, 0.07, 0.22);

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void sky() {
	float height = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 low = mix(night_low, day_low, day);
	vec3 high = mix(night_high, day_high, day);
	vec3 color = mix(low, high, pow(height, 0.5));
	vec2 plane = vec2(atan(EYEDIR.x, -EYEDIR.z) * 3.0, EYEDIR.y * 7.0);
	float puff = noise(plane * 1.3) * 0.55 + noise(plane * 2.9) * 0.3 + noise(plane * 6.1) * 0.15;
	float cloud = smoothstep(0.5, 0.58, puff) * smoothstep(0.02, 0.2, height);
	color = mix(color, mix(night_low * 0.75, vec3(1.0), day), cloud * mix(0.35, 0.9, day));
	vec2 cell = floor(plane * 26.0);
	float star = step(0.985, hash(cell)) * smoothstep(0.35, 0.0, length(fract(plane * 26.0) - 0.5));
	color += star * (1.0 - day) * (1.0 - cloud) * smoothstep(0.03, 0.25, height);
	float moon = distance(normalize(EYEDIR), normalize(vec3(0.42, 0.36, -1.0)));
	color = mix(color, vec3(1.0, 0.95, 0.82), smoothstep(0.075, 0.07, moon) * (1.0 - day));
	COLOR = color;
}
