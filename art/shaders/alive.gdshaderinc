// Le mouvement perpétuel des personnages : la poitrine se gonfle, le buste se balance, la tête
// regarde autour d'elle, la main remue ce qu'elle tient. Le bas du corps et les mains posées
// sur la table ne bougent pas. Le même calcul sert au dessin et à son trait d'encre.
uniform mat4 to_body = mat4(1.0);      // de la pièce vers le personnage entier
uniform mat4 from_body = mat4(1.0);
uniform float neck = 1.15;             // hauteur du cou
uniform float turn = 0.2;              // de combien la tête tourne (radians)
uniform float sway = 0.03;             // balancement du buste
uniform float breath = 0.012;
uniform float phase = 0.0;
uniform vec4 hand = vec4(0.0);         // place de la main qui remue, et de combien

// Va vers -1, 0 ou 1 et s'y arrête un moment : un regard, pas une hélice.
float glance(float x) { return smoothstep(0.2, 0.65, x) - smoothstep(0.2, 0.65, -x); }

void live(inout vec3 vertex, inout vec3 normal, float grow) {
	vec3 p = (to_body * vec4(vertex, 1.0)).xyz;
	vec3 n = normalize(transpose(mat3(from_body)) * normal);
	p += n * grow;
	float t = TIME + phase;
	float low = smoothstep(0.2, neck, p.y);
	float high = smoothstep(neck - 0.16, neck + 0.14, p.y);
	float air = sin(t * 1.9);
	p += normalize(vec3(p.x, 0.0, p.z) + vec3(0.0001)) * breath * air * low * (1.0 - high);
	p.y += breath * air * low;
	float yaw = turn * high * glance(sin(t * 0.43) + 0.6 * sin(t * 0.27 + 2.0));
	float tilt = turn * 0.3 * high * sin(t * 0.61 + 1.3);
	float nod = turn * 0.45 * high * glance(sin(t * 0.37 + 4.0) * 1.1);
	vec3 pivot = vec3(0.0, neck, 0.02);
	mat3 around = mat3(vec3(cos(yaw), 0.0, -sin(yaw)), vec3(0.0, 1.0, 0.0), vec3(sin(yaw), 0.0, cos(yaw)));
	mat3 aside = mat3(vec3(cos(tilt), sin(tilt), 0.0), vec3(-sin(tilt), cos(tilt), 0.0), vec3(0.0, 0.0, 1.0));
	mat3 down = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(nod), sin(nod)), vec3(0.0, -sin(nod), cos(nod)));
	mat3 head = around * aside * down;
	p = pivot + head * (p - pivot);
	n = head * n;
	p.x += sway * low * low * sin(t * 0.71);
	p.z += sway * 0.7 * low * low * sin(t * 0.53 + 1.0);
	float near_hand = (1.0 - smoothstep(0.3, 0.7, distance(p, hand.xyz))) * hand.w;
	p += vec3(0.4 * sin(t * 1.1), abs(sin(t * 0.8)) + 0.3 * sin(t * 2.3), 0.3 * sin(t * 0.9)) * near_hand;
	vertex = (from_body * vec4(p, 1.0)).xyz;
	normal = normalize(transpose(mat3(to_body)) * n);
}
