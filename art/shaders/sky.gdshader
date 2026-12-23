shader_type sky;
// Le ciel de la zone 1, et celui qu'on voit à travers la serre. day = 1 : plein jour avec des nuages ; day = 0 : crépuscule étoilé.
uniform float day : hint_range(0.0, 1.0) = 1.0;
uniform vec3 day_low : source_color = vec3(0.5, 0.5, 0.45);
uniform vec3 day_high : source_color = vec3(0.2, 0.24, 0.28);
uniform vec3 night_low : source_color = vec3(0.2, 0.12, 0.17);
uniform vec3 night_high : source_color = vec3(0.025, 0.025, 0.05);
// Le soleil de la serre (0 : pas de soleil).
uniform float sun = 0.0;
uniform vec3 sun_way = vec3(0.30, 0.17, -1.0);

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
	float cloud = smoothstep(0.4, 0.72, puff) * smoothstep(0.02, 0.2, height);
	color = mix(color, mix(night_low * 0.6, vec3(0.34, 0.35, 0.34) + 0.12 * puff, day), cloud * mix(0.35, 0.9, day));
	vec2 cell = floor(plane * 26.0);
	float star = step(0.985, hash(cell)) * smoothstep(0.35, 0.0, length(fract(plane * 26.0) - 0.5));
	color += star * (1.0 - day) * (1.0 - cloud) * smoothstep(0.03, 0.25, height);
	float moon = distance(normalize(EYEDIR), normalize(vec3(0.42, 0.36, -1.0)));
	color = mix(color, vec3(1.0, 0.95, 0.82), smoothstep(0.075, 0.07, moon) * (1.0 - day));
	float near_sun = distance(normalize(EYEDIR), normalize(sun_way));
	vec3 warm = vec3(1.0, 0.78, 0.42);
	color += warm * sun * (0.55 * exp(-near_sun * 5.0) + 0.5 * exp(-near_sun * 16.0));
	color = mix(color, vec3(3.0, 2.6, 1.8), sun * smoothstep(0.078, 0.066, near_sun));
	COLOR = color;
}
