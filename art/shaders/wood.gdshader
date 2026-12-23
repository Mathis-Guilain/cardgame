shader_type spatial;
// Des planches de vrai bois : chaque planche a sa teinte, ses veines (une photo), ses nœuds,
// ses bords usés et la crasse dans les joints.
uniform vec3 base : source_color = vec3(0.4, 0.25, 0.15);
uniform float plank = 0.4;
uniform bool along_z = false;
uniform bool upright = false; // planches d'un mur : on regarde la hauteur
uniform float shine = 0.35;
uniform sampler2D detail : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 spot;
varying vec3 facing;

float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	spot = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	facing = NORMAL;
}
void fragment() {
	vec3 side = abs(facing);
	vec3 a_way = along_z ? vec3(0, 0, 1) : vec3(1, 0, 0);
	vec3 c_way = upright ? vec3(0, 1, 0) : (along_z ? vec3(1, 0, 0) : vec3(0, 0, 1));
	// Sur les tranches, les veines suivent la face.
	if (dot(side, a_way) > 0.7) { a_way = along_z ? vec3(1, 0, 0) : vec3(0, 0, 1); }
	if (dot(side, c_way) > 0.7) { c_way = upright ? vec3(0, 0, 1) : vec3(0, 1, 0); }
	float across = dot(spot, c_way) + 50.0 * plank;
	float along = dot(spot, a_way);
	float row = floor(across / plank);
	float inside = fract(across / plank);
	float one = hash(vec2(row, 1.0));
	along += hash(vec2(row, 3.0)) * 9.0;
	vec2 uv = vec2(along * 0.85, across * 1.7 + one * 5.0);
	vec3 photo = texture(detail, uv).rgb;
	vec3 fine = texture(detail, uv * 3.1).rgb;
	float knot = smoothstep(0.8, 0.95, noise(vec2(along * 1.3 + 7.0, across * 3.0 + row * 5.0)));
	float edge = min(inside, 1.0 - inside) * plank; // mètres jusqu'au joint
	float gap = smoothstep(0.0025, 0.009, edge);
	float dirt = noise(vec2(along * 1.1, across * 2.3)) * 0.6 + noise(vec2(along * 6.0, across * 9.0)) * 0.4;
	vec3 color = base * photo * mix(vec3(1.0), fine * 1.35, 0.2) * 1.4 * mix(0.72, 1.18, one);
	color = mix(color, base * 0.3, knot * 0.6);
	color *= mix(0.6, 1.0, smoothstep(0.0, 0.05, edge)); // crasse près du joint
	color *= mix(1.0, 0.8, smoothstep(0.45, 0.85, dirt));
	float worn = smoothstep(0.62, 0.8, noise(vec2(along * 3.0 + 3.0, across * 14.0))) * smoothstep(0.55, 0.9, one + dirt * 0.4);
	color = mix(color, base * 1.35, worn * 0.25);
	ALBEDO = color * mix(0.12, 1.0, gap);
	vec3 bump = texture(bumps, uv).rgb * 2.0 - 1.0;
	float slope = (inside < 0.5 ? 1.0 : -1.0) * (1.0 - smoothstep(0.0, 0.012, edge)) * -0.7;
	vec3 push = a_way * bump.x * 0.5 + c_way * (bump.y * 0.5 + slope);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(normalize(MODEL_NORMAL_MATRIX * push + vec3(0.00001)) * length(push), 0.0)).xyz);
	ROUGHNESS = clamp(mix(0.95, 1.0 - shine, gap) + dirt * 0.25 - photo.g * 0.15, 0.2, 1.0);
	SPECULAR = 0.4;
}
