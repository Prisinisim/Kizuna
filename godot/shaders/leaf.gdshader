shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/lit.gdshaderinc"
// trees and bushes: painted leaf clusters lit as one round crown
uniform sampler2D leaf : filter_linear_mipmap, repeat_disable;
uniform bool cut = true;
varying vec3 wp;
varying vec3 wn;
varying vec4 vc;
varying float lf;
void vertex() {
	vec4 mt = unpack(CUSTOM0.x); lf = mt.z == 9.0 ? 1.0 : 0.0; vc = vec4(s2l(COLOR.rgb), COLOR.a);
	if (lf > 0.5) vc.rgb *= s2l(INSTANCE_CUSTOM.rgb);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (mt.w > 0.0) { float t = TIME * 1.3 + MODEL_MATRIX[3].x * 0.7 + MODEL_MATRIX[3].z * 0.5; vec3 o = vec3(sin(t + wp.x * 1.5) + 0.5 * sin(t * 2.7 + wp.y * 4.0 + wp.z * 3.0), 0.4 * sin(t * 1.9 + wp.x * 3.0), sin(t * 0.8 + 2.0)) * mt.w * 0.07; VERTEX += (inverse(MODEL_MATRIX) * vec4(o, 0.0)).xyz; }
}
void fragment() {
	vec4 t = texture(leaf, UV); if (t.a < 0.45) discard;
	if (cut && see_cut(wp, FRAGCOORD.xy)) discard;
	vec3 N = normalize(wn), V = normalize(CAMERA_POSITION_WORLD - wp); float ao = vc.a;
	vec3 a = vc.rgb * mix(vec3(1.0), s2l(t.rgb), 0.92);
	float nl = dot(N, sun_dir), dm = clamp((nl + 0.30) / 1.30, 0.0, 1.0);
	vec3 L = mix(gnd_col, sky_col, N.y * 0.5 + 0.5) * ao + sun_col * dm * mix(ao, 1.0, 0.3) * 1.08;
	vec3 c = a * L + a * vec3(0.55, 0.62, 0.20) * sun_col * lf * ao * 0.20 * (1.0 - dm * 0.5);
	c += sun_col * 0.05 * lf * pow(max(dot(N, normalize(sun_dir + V)), 0.0), 12.0);
	c = mix(c, flash.rgb, flash.a);
	ALBEDO = finish(c, length(CAMERA_POSITION_WORLD - wp));
}
