shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
// drifting mist that hides a path
uniform sampler2D nz : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying float s;
void vertex() {
	s = float(INSTANCE_ID);
	vec4 c = MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	c.x += sin(TIME * 0.5 + s * 2.1 + c.z) * 0.12;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], c);
	wp = c.xyz + VERTEX;
}
void fragment() {
	vec2 d = (UV - 0.5) * 2.0; float r = dot(d, d);
	float n = texture(nz, wp.xy * 0.17 + vec2(TIME * 0.02, s * 0.27)).r * 0.6 + texture(nz, wp.xy * 0.4 - vec2(TIME * 0.03, s * 0.4)).r * 0.4;
	ALPHA = clamp((1.0 - r) * 1.5, 0.0, 1.0) * smoothstep(0.22, 0.75, n + (1.0 - r) * 0.25) * 0.62;
	ALBEDO = mix(vec3(0.74, 0.66, 0.90), vec3(0.97, 0.95, 1.0), n);
}
