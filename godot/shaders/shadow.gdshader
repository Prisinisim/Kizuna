shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix, cull_disabled;
// a soft shadow thrown on the ground along the light, shaped like an upright body with a round head
global uniform vec3 sun_dir;
global uniform vec4 lamp_col;
global uniform sampler2D smap : repeat_disable, filter_linear;
global uniform vec4 smap_rect;
global uniform vec4 slope;
varying vec2 g;
uniform vec2 size = vec2(0.26, 1.2);
uniform float up = 0.0;
uniform float fadeo = 1.0;
varying vec2 p;
void vertex() { p = VERTEX.xz; g = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec2 d = -sun_dir.xz / sun_dir.y * 0.8; vec2 a = d * up, b = d * (up + size.y - size.x), q = p - a, e = b - a;
	float h = clamp(dot(q, e) / dot(e, e), 0.0, 1.0); float r = mix(size.x, size.x * 1.15, h);
	float sf = mix(0.38, 0.45, h); float s = (1.0 - smoothstep(r * (1.0 - sf), r * (1.0 + sf), length(q - e * h))) * mix(1.0, 0.86, h);
	if (slope.z > 0.5) s *= 1.0 - textureLod(smap, (g - smap_rect.xy) * smap_rect.zw, 0.0).b;
	float c = 1.0 - smoothstep(0.0, size.x * 1.9, length(p * vec2(1.0, 1.25)));
	ALBEDO = vec3(0.04, 0.08, 0.15); ALPHA = (1.0 - (1.0 - s * lamp_col.a * 0.60) * (1.0 - c * c * 0.50)) * fadeo;
}
