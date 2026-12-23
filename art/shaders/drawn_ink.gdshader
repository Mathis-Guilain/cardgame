shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Le contour à l'encre d'un personnage. Le trait n'est pas régulier, et il est « redessiné »
// quelques fois par seconde, comme dans un vieux dessin animé.
#include "res://art/shaders/alive.gdshaderinc"
uniform vec3 ink : source_color = vec3(0.045, 0.03, 0.04);
uniform float width = 0.011;

void vertex() {
	vec3 spot = (to_body * vec4(VERTEX, 1.0)).xyz * 9.0 + vec3(floor(TIME * 3.0) * 1.7 + phase);
	float hand_drawn = 1.0 + 0.4 * sin(spot.x + 2.0 * sin(spot.y * 0.7)) * sin(spot.y * 1.3 + spot.z);
	live(VERTEX, NORMAL, width * hand_drawn);
}
void fragment() { ALBEDO = ink; }
