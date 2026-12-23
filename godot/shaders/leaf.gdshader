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
	VERTEX *= stays(MODEL_MATRIX); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (mt.w > 0.0) { float t = TIME * 1.3 + MODEL_MATRIX[3].x * 0.7 + MODEL_MATRIX[3].z * 0.5; vec3 o = vec3(sin(t + wp.x * 1.5) + 0.5 * sin(t * 2.7 + wp.y * 4.0 + wp.z * 3.0), 0.4 * sin(t * 1.9 + wp.x * 3.0), sin(t * 0.8 + 2.0)) * mt.w * 0.07; VERTEX += (inverse(MODEL_MATRIX) * vec4(o, 0.0)).xyz; }
}
void fragment() {
	vec4 t = texture(leaf, UV); if (t.a < 0.45) discard;
	if (cut && shot.x <= 0.0 && see_cut(wp, FRAGCOORD.xy)) discard;
	vec3 N = normalize(wn), V = normalize(CAMERA_POSITION_WORLD - wp); float ao = vc.a;
	vec3 a = vc.rgb * mix(vec3(1.0), s2l(t.rgb), 0.92);
	float tl = dot(s2l(t.rgb), vec3(0.3, 0.5, 0.2)); if (fine > 1.5) N = raise(N, wp, tl * 0.10, smoothstep(24.0, 9.0, length(CAMERA_POSITION_WORLD - wp)) * lf);
	float shine = 0.0; if (wet.x > 0.0) { soak(a, shine, smoothstep(-0.5, 0.5, N.y) * 0.8); }
	float nl = dot(N, sun_dir), dm = clamp((nl + 0.22) / 1.22, 0.0, 1.0), lsh = sun_on(wp, 0.30);
	lsh = mix(1.0, lsh, 0.86); float deep = mix(ao, 1.0, 0.25);
	vec3 L = soft_light(N) * ao + sun_col * dm * lsh * deep * 1.06 + lantern(wp, N, 0.5) * deep;
	vec3 c = a * L;
	// light that comes through a leaf is brighter and yellower than light that bounces off it
	float thr = clamp(0.35 - nl * 0.65, 0.0, 1.0) * 0.55 + 0.20; vec3 gt = mix(a, a * vec3(1.25, 1.18, 0.55), step(a.r, a.g));
	float pale = step(a.g, a.r) * smoothstep(0.25, 0.55, a.b); c *= 1.0 - 0.20 * pale; c += gt * sun_col * lf * thr * lsh * ao * ao * mix(0.62, 0.22, pale);
	float fr = pow(1.0 - clamp(abs(dot(N, V)), 0.0, 1.0), 3.0); c += (sky_col * 0.10 + sun_col * 0.10 * lsh) * fr * lf * ao;
	c += sun_col * 0.10 * lf * lsh * pow(max(dot(N, normalize(sun_dir + V)), 0.0), 18.0) * smoothstep(0.35, 0.8, tl);
	if (shine > 0.0) c += around(reflect(-V, N), 0.35) * shine * (0.05 + 0.30 * fr) * smoothstep(0.30, 0.75, tl) * ao * lf;
	c = mix(c, flash.rgb, flash.a);
	ALBEDO = finish(c, length(CAMERA_POSITION_WORLD - wp));
}
