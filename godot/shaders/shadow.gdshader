shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix, cull_disabled;
// a soft shadow thrown on the ground along the light, shaped like an upright body with a round head
global uniform vec3 sun_dir;
global uniform vec4 lamp_col;
uniform vec2 size = vec2(0.26, 1.2);
uniform float up = 0.0;
uniform float fadeo = 1.0;
varying vec2 p;
void vertex() { p = VERTEX.xz; }
void fragment() {
	vec2 d = -sun_dir.xz / sun_dir.y * 0.8; vec2 a = d * up, b = d * (up + size.y - size.x), q = p - a, e = b - a;
	float h = clamp(dot(q, e) / dot(e, e), 0.0, 1.0); float r = mix(size.x, size.x * 1.15, h);
	float s = 1.0 - smoothstep(r * 0.62, r * 1.18, length(q - e * h));
	float c = 1.0 - smoothstep(0.0, size.x * 1.5, length(p * vec2(1.0, 1.25)));
	ALBEDO = vec3(0.05, 0.09, 0.10); ALPHA = max(s * lamp_col.a * 0.82, c * 0.42) * fadeo;
}
