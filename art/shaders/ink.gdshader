shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Contour noir autour d'une forme, comme le trait des dessins des cartes.
uniform vec3 ink : source_color = vec3(0.09, 0.05, 0.07);
uniform float width = 0.012;
uniform int shape = 0; // 0 : lisse, 1 : boîte, 2 : cylindre
void vertex() {
	vec3 size = max(vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)), vec3(0.0001));
	if (shape == 1) {
		VERTEX += sign(VERTEX) * width / size;
	} else if (shape == 2) {
		vec2 out_dir = length(VERTEX.xz) > 0.0001 ? normalize(VERTEX.xz) : vec2(0.0);
		VERTEX += vec3(out_dir.x, sign(VERTEX.y), out_dir.y) * width / size;
	} else {
		VERTEX += normalize(NORMAL / size) * width / size;
	}
}
void fragment() { ALBEDO = ink; }
