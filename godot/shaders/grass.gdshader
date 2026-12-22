shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/lit.gdshaderinc"
// blades, flowers and petals: coloured per point, bent by the wind and pushed aside by feet
global uniform vec4 feet;
varying vec3 col;
void vertex() {
	vec4 mt = unpack(CUSTOM0.x); vec3 a = s2l(COLOR.rgb); if (mt.z == 9.0) a *= INSTANCE_CUSTOM.rgb;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 N = normalize(mat3(MODEL_MATRIX) * NORMAL);
	float g = sin(TIME * 1.1 - wp.x * 0.55 + wp.z * 0.35), t = TIME * 2.4 + wp.x * 2.1 + wp.z * 1.7;
	vec3 o = vec3(0.09 + 0.10 * g + 0.05 * sin(t), -0.02, 0.04 * sin(t * 0.8)) * mt.w;
	vec2 d = wp.xz - feet.xz; float l = length(d); o.xz += d / max(l, 0.05) * mt.w * 0.30 * smoothstep(0.62, 0.12, l); o.y -= mt.w * 0.12 * smoothstep(0.5, 0.1, l);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(o, 0.0)).xyz;
	vec4 lm = ground_light(wp); float dm = clamp((dot(N, sun_dir) + 0.3) / 1.3, 0.0, 1.0);
	vec3 c = a * (mix(gnd_col, sky_col, N.y * 0.5 + 0.5) * (0.56 + 0.44 * lm.a) + sun_col * dm * lm.a * (1.0 + 0.16 * g * mt.w) + lm.rgb);
	col = finish(c, length(CAMERA_POSITION_WORLD - wp));
}
void fragment() { ALBEDO = col; }
