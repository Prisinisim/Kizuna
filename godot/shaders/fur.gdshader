shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix;
#include "res://shaders/lit.gdshaderinc"
// soft fur: the same skin drawn a few times, each a little further out. every hair thins and fades towards its tip
uniform sampler2D fur : filter_linear_mipmap, repeat_enable;
uniform float shells = 12.0;
uniform float flen = 0.045;
uniform float fden = 7.0;
varying vec3 op;
varying vec3 on;
varying vec3 wp;
varying vec3 wn;
varying vec4 vc;
varying float sh;
varying vec4 lmv;
void vertex() {
	vec4 mt = unpack(CUSTOM0.x); sh = (float(INSTANCE_ID) + 1.0) / shells;
	op = VERTEX; on = NORMAL; vc = vec4(s2l(COLOR.rgb), COLOR.a);
	vec3 comb = vec3(sign(VERTEX.x) * 0.25, -0.55, -0.55); comb -= NORMAL * dot(comb, NORMAL);
	vec3 v = VERTEX + (NORMAL * sh * (1.0 - 0.25 * sh) + comb * sh * sh * 0.95) * flen * mt.w, n = NORMAL;
	if (rig) pose(CUSTOM1.x, v, n);
	VERTEX = v; NORMAL = n;
	wp = (MODEL_MATRIX * vec4(v, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * n); lmv = ground_light(MODEL_MATRIX[3].xyz);
}
void fragment() {
	vec3 aw = pow(abs(on), vec3(6.0)); aw /= aw.x + aw.y + aw.z;
	vec4 f = texture(fur, op.zy * fden) * aw.x + texture(fur, op.xz * fden) * aw.y + texture(fur, op.xy * fden) * aw.z;
	float clump = texture(fur, (abs(on.x) > 0.7 ? op.zy : op.xy) * fden * 0.21).g;
	float hair = f.r * (0.72 + 0.5 * clump) - sh * 0.80;
	vec3 N = normalize(wn), V = normalize(CAMERA_POSITION_WORLD - wp); float nv = clamp(dot(N, V), 0.0, 1.0);
	// at the outline the hairs lie side by side and blur into a soft edge instead of breaking into dots
	float w = max(fwidth(hair), 0.10); float al = smoothstep(-w * 0.5, w * 0.9, hair) * mix(1.0, 0.72, sh);
	al *= smoothstep(0.0, 0.30, nv + (1.0 - sh) * 0.25); if (al < 0.02) discard;
	float ao = vc.a * mix(0.66, 1.06, sh);
	vec3 a = vc.rgb * tint.rgb * (0.82 + 0.34 * clump) * mix(1.0, 1.26, sh);
	float nl = dot(N, sun_dir), dm = clamp((nl + 0.35) / 1.35, 0.0, 1.0);
	float lsh = slope.z > 0.5 ? mix(1.0, sun_on(wp, 0.16), 0.92) : lmv.a;
	vec3 L = soft_light(N) * ao + sun_col * dm * lsh * mix(ao, 1.0, 0.25) + lmv.rgb;
	{ vec3 kd = key_pos - wp; float kl = length(kd); L += key_col * clamp((dot(N, kd / kl) + 0.35) / 1.35, 0.0, 1.0) / (1.0 + kl * kl * key_fall) * mix(ao, 1.0, 0.4) * 0.85; }
	vec3 c = a * L; float fr = pow(1.0 - nv, 2.5);
	c += (sky_col * 0.6 + sun_col * 0.55 * lsh) * fr * 0.55 * sh * mix(vec3(1.0), a * 2.0, 0.7) * clamp(N.y * 0.6 + 0.5, 0.0, 1.0);
	vec3 H = normalize(sun_dir + V); c += sun_col * lsh * pow(max(dot(N, H), 0.0), 9.0) * 0.07 * sh;
	ALBEDO = finish(c, length(CAMERA_POSITION_WORLD - wp)); ALPHA = al;
}
