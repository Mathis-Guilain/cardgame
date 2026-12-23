shader_type spatial;
render_mode depth_draw_never;
// Un verre, une lentille : presque rien, et un reflet net. Il suit la tête comme le reste.
#include "res://art/shaders/alive.gdshaderinc"
uniform vec3 paint = vec3(1.0);
uniform float clear = 0.2;
void vertex() { live(VERTEX, NORMAL, 0.0); }
void fragment() { ALBEDO = paint; ALPHA = clear; ROUGHNESS = 0.05; }
