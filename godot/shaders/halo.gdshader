shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// the soft round glow in the air about a lit lantern
uniform float dark = 0.0;
varying float sd;
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz; float s = length(MODEL_MATRIX[0].xyz); sd = c.x * 3.1 + c.z * 1.7;
	vec3 p = c + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y + INV_VIEW_MATRIX[2].xyz * 0.45) * s;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0, a = pow(max(1.0 - r, 0.0), 2.2) * 0.42 + pow(max(1.0 - r * 2.6, 0.0), 2.0) * 0.30;
	ALBEDO = vec3(1.0, 0.50, 0.17) * a * dark * (0.93 + 0.07 * sin(TIME * 2.3 + sd));
}
