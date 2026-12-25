shader_type spatial;
render_mode unshaded, cull_back;
#include "res://shaders/lit.gdshaderinc"
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform float glowk = 1.0;
uniform float dscale = 6.0;
uniform float blink = 0.0;
uniform vec4 lidc = vec4(0.98, 0.80, 0.68, 1.0);
uniform vec3 zc[9];         // the player's own colours: skin, hair, clothes, trim, sash, trousers, cord
uniform vec2 iris_uv = vec2(0.0);
uniform float dissolve = 0.0;
uniform bool cut = false;
uniform float lit = 0.0;   // 1: the picture's alpha says where it glows
varying vec4 lmv;
varying float sky_in;
varying vec4 mt;
varying vec3 op;
varying vec3 on;
varying vec3 wp;
varying vec3 wn;
varying vec4 vc;
varying vec4 rt;
void vertex() {
	mt = unpack(CUSTOM0.x); op = VERTEX; on = NORMAL; vc = vec4(s2l(COLOR.rgb), COLOR.a); rt = INSTANCE_CUSTOM;
	int zn = int(CUSTOM1.x + 0.5) >> 16; if (zn > 0) { vc.rgb *= zc[zn]; if (zn == 8) UV += iris_uv; }
	if (rig) { vec3 v = VERTEX, n = NORMAL; pose(CUSTOM1.x, v, n); VERTEX = v; NORMAL = n; }
	if (!rig) VERTEX *= stays(MODEL_MATRIX);
	if (mt.w > 0.0 && mt.z != 4.0) {
		vec3 o = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float t = TIME * 1.6 + o.x * 0.9 + o.z * 0.7;
		VERTEX.x += mt.w * 0.10 * (sin(t) + 0.5 * sin(t * 2.3 + o.y * 3.0)); VERTEX.z += mt.w * 0.06 * sin(t * 1.3 + 1.7);
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (rig) lmv = ground_light(MODEL_MATRIX[3].xyz); else { lmv = ground_light(wp); if (slope.z < 0.5) lmv.a = mix(lmv.a, 1.0, clamp(wp.y * 0.9, 0.0, 1.0)); }
	sky_in = 1.0; if (slope.z > 0.5) sky_in = mix(shade_map(rig ? MODEL_MATRIX[3].xz : wp.xz).g, 1.0, rig ? 0.45 : clamp(wp.y * 1.6 + 0.35, 0.0, 1.0));
	lmv.rgb *= exp(-max(wp.y - 0.8, 0.0) * 0.5);
}
// overlapping rounded scales: height 0 at the edge of a scale, 1 at its middle
float scales(vec2 p) {
	for (int i = 0; i < 3; i++) { float r = floor(p.x) + 1.0 - float(i), o = 0.5 * mod(r, 2.0); vec2 c = vec2(r - 0.1, floor(p.y - o) + 0.5 + o), d = (p - c) / vec2(1.12, 0.60); float l = dot(d, d); if (l < 1.0) return sqrt(1.0 - l); }
	return 0.0;
}
// An eye, drawn here and not read from the picture, so its edges stay as fine as the screen allows. The picture
// gives the white of the eye and, in its last rows, each eye's colours and shape. q: across the iris, -1 to 1
vec4 iris_ink(float i, float s) { return textureLod(atlas, vec2((mod(i, 8.0) * 256.0 + s * 64.0 + 32.0) / 2048.0, (800.0 + floor(i / 8.0) * 64.0) / 1024.0), 0.0); }
float dot_at(vec2 q, vec2 c, vec2 r, float aa) { r = max(r, vec2(aa * 0.9)); float e = aa / min(r.x, r.y); return 1.0 - smoothstep(1.0 - e, 1.0 + e, length((q - c) / r)); }
vec3 bright_eye(vec2 uv, vec2 fw, vec3 white, out float shine) {
	vec2 g = uv * vec2(8.0, 16.0 / 3.0), ce = floor(g); float i = ce.x + ce.y * 8.0; shine = 0.0;
	vec4 sh = iris_ink(i, 3.0); if (sh.b > 0.9) return white;   // a crest, not an eye
	vec2 rr = sh.rg * 127.5, q = (g - ce - 0.5) * vec2(256.0, 192.0) / rr; float aa = 0.62 * max(fw.x * 2048.0 / rr.x, fw.y * 1024.0 / rr.y), r = length(q);
	vec3 mid = iris_ink(i, 0.0).rgb, dark = iris_ink(i, 1.0).rgb, light = iris_ink(i, 2.0).rgb;
	vec3 b = mix(dark, mid, smoothstep(-0.85, 0.05, q.y)); b = mix(b, light, smoothstep(-0.05, 0.95, q.y) * 0.62);
	float an = atan(q.y, q.x); b *= 1.0 + (sin(an * 37.0) + sin(an * 61.0 + 2.0)) * 0.055 * smoothstep(0.36, 0.55, r) * smoothstep(1.0, 0.8, r) * clamp(1.2 - aa * 14.0, 0.0, 1.0);
	b += light * 0.42 * smoothstep(1.0, 0.0, length((q - vec2(0.0, 0.60)) / vec2(0.78, 0.46)));   // light gathers low in the iris
	b = mix(b, dark * 0.50, smoothstep(0.74, 0.98, r) * 0.92);
	vec2 pr = (sh.b < 0.2) ? vec2(0.41) : ((sh.b < 0.45) ? vec2(0.20, 0.86) : vec2(0.46, 0.62));
	b = mix(b, dark * 0.16, dot_at(q, vec2(0.0), pr, aa)); b *= mix(0.58, 1.0, smoothstep(-0.98, -0.30, q.y));
	float ir = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, r);
	float tw = 0.012 * sin(TIME * 2.1);   // wet light is never quite still
	shine = max(dot_at(q, vec2(-0.31, -0.38), vec2(0.30, 0.29), aa), 0.88 * dot_at(q, vec2(0.40 + tw, 0.46), vec2(0.150, 0.125), aa));
	shine = max(shine, 0.70 * dot_at(q, vec2(0.33, -0.50 - tw), vec2(0.075, 0.065), aa));
	b += mix(light, vec3(0.75, 0.88, 1.0), 0.45) * (0.17 * smoothstep(-0.10, -0.75, q.y) * smoothstep(0.98, 0.70, r));   // the sky, faint in the upper half
	b += light * 0.30 * smoothstep(0.09, 0.02, abs(r - 0.84)) * smoothstep(0.45, 0.95, q.y);   // and a thin lit rim below
	return mix(white, b, ir);
}
void fragment() {
	if (cut && see_cut(wp, FRAGCOORD.xy)) discard;
	int k = int(mt.z + 0.5);
	vec3 N = normalize(wn), V = normalize(CAMERA_POSITION_WORLD - wp);
	vec4 at = texture(atlas, UV); vec2 uw = vec2(length(vec2(dFdx(UV.x), dFdy(UV.x))), length(vec2(dFdx(UV.y), dFdy(UV.y)))); float shine = 0.0;
	if (k == 12) at.rgb = bright_eye(UV, uw, at.rgb, shine);
	if (k == 13 && UV.x > 5.0) {
		at = vec4(1.0); float h = scales(UV), fw = smoothstep(0.75, 0.25, max(fwidth(UV.x), fwidth(UV.y))); vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
		vec3 n0 = normalize(cross(dx, dy)); vec3 g = cross(dy, n0) * dFdx(h) + cross(n0, dx) * dFdy(h); float dt = max(abs(dot(dx, cross(dy, n0))), 1e-7);
		vec3 gw = (INV_VIEW_MATRIX * vec4(g / dt, 0.0)).xyz; gw *= 0.022 * fw * smoothstep(0.05, 0.5, h); N = normalize(N - gw / max(length(gw) / 0.55, 1.0)); at.rgb = vec3(mix(0.88, mix(0.42, 1.18, smoothstep(0.0, 0.75, h)), fw));
	}
	vec3 a = vc.rgb * ((k == 2) ? vec3(1.0) : s2l(at.rgb)) * (cut ? vec3(1.0) : tint.rgb);
	if (cut && k == 14) { vec3 rc = s2l(rt.rgb); a = rc * pow(dot(a, vec3(0.3, 0.5, 0.2)) * 7.0, 1.45) * 0.92; }
	float gl = mt.x, ao = vc.a, det = 0.5;
	if (wet.x > 0.0 && k != 12) soak(a, gl, smoothstep(-0.25, 0.55, N.y) * sky_in * (k == 3 ? 0.0 : (rig ? 0.45 : 1.0)));
	if (k == 1 || k == 2 || k == 4 || (k > 5 && k < 10) || k > 12) {
		vec3 aw = pow(abs(on), vec3(4.0)); aw /= aw.x + aw.y + aw.z;
		vec3 q = op * dscale; if (k == 2 || k == 4) q *= vec3(1.3, 0.45, 1.3); if (k == 6) q *= 0.42;
		if (k == 2) det = texture(detail, UV).g * 0.6 + texture(detail, UV * vec2(2.7, 1.3)).g * 0.4;
		else { vec4 d = texture(detail, q.zy) * aw.x + texture(detail, q.xz) * aw.y + texture(detail, q.xy) * aw.z;
		det = (k == 1) ? d.r : ((k == 2 || k == 4 || k == 8) ? d.g : ((k == 6) ? d.g * 0.65 + d.a * 0.35 : d.b)); }
		float amt = (k == 1) ? 0.30 : ((k == 2) ? 0.55 : ((k == 4) ? 0.45 : ((k == 13) ? 0.3 : ((k == 7 && rig) ? 0.28 : ((k == 6) ? 0.42 : 0.9)))));
		a *= 1.0 + (det - 0.5) * 2.0 * amt;
	}
	float far = length(CAMERA_POSITION_WORLD - wp), near = smoothstep(26.0, 9.0, far);
	if (fine > 0.5 && k != 0 && k != 3 && k != 12 && k != 13) {   // weave, grain and chips you can almost feel
		float hi = (k == 1) ? 0.016 : ((k == 2) ? 0.0 : ((k == 4) ? 0.018 : ((k == 6) ? 0.030 : ((k == 7) ? 0.030 : ((k == 8) ? 0.055 : ((k == 14) ? 0.020 : 0.0))))));
		if (hi > 0.0) N = raise(N, wp, det * hi, near);
	}
	ao *= sky_in;
	vec3 lp = lmv.rgb; float lsh = lmv.a;
	if (slope.z > 0.5) lsh = mix(1.0, sun_on(wp + N * 0.03, rig ? 0.14 : 0.10), lamp_col.a > 0.0 ? 0.92 : 0.0);
	float nl = dot(N, sun_dir), wr = (k == 3) ? 0.45 : ((k == 4 || k == 2) ? 0.35 : 0.12);
	float dm = clamp((nl + wr) / (1.0 + wr), 0.0, 1.0);
	float sao = mix(ao, 1.0, 0.35);
	vec3 L = soft_light(N) * ao + sun_col * dm * lsh * sao + lp * mix(ao, 1.0, 0.4) * (0.6 + 0.4 * N.y);
	// skin and fur let light through and never go grey in the shade
	if (k == 3) L += vec3(0.20, 0.055, 0.03) * (1.0 - dm * 0.6) * mix(0.4, 1.0, ao) * (0.4 + 0.6 * lsh);
	vec3 kd = key_pos - wp; float kl = length(kd); kd /= kl;
	L += key_col * clamp((dot(N, kd) + wr) / (1.0 + wr), 0.0, 1.0) / (1.0 + kl * kl * key_fall) * sao;
	vec3 c = a * L;
	if (k == 3) c += a * vec3(0.55, 0.11, 0.05) * clamp(dm * (1.0 - dm) * 3.2, 0.0, 1.0) * sun_col * 0.45 * lsh;
	// polish: a tight highlight from the sun, and the whole sky mirrored softly in whatever is smooth
	float ro = clamp(1.0 - gl * 0.92 + ((k == 6 || k == 7 || k == 14 || k == 5) ? (0.5 - det) * 0.30 : 0.0), 0.05, 1.0), NV = clamp(dot(N, V), 0.0, 1.0);
	vec3 H = normalize(sun_dir + V); float nh = max(dot(N, H), 0.0), al = max(ro * ro, 0.012), dn = nh * nh * (al * al - 1.0) + 1.0;
	float sp = min(al * al / (dn * dn) * 0.25 / max(0.08, mix(al, 1.0, max(dot(V, H), 0.0))), 5.0) * clamp(nl * 4.0, 0.0, 1.0); vec3 F0 = vec3(0.045);
	if (k == 5) F0 = a * 1.25;
	if (k == 14 || k == 11) F0 = vec3(0.09);
	vec3 F = F0 + (max(vec3(1.0 - ro), F0) - F0) * pow(1.0 - NV, 5.0);
	if (k == 2) {
		vec3 T = normalize(vec3(0.0, 1.0, 0.0) - N * N.y + vec3(0.0, 1e-3, 0.0)); float s1 = dot(T, H) + (det - 0.5) * 0.34, s2 = dot(T, H) + 0.22 + (det - 0.5) * 0.5;
		c += (vec3(1.0, 0.92, 0.84) * pow(clamp(1.0 - s1 * s1, 0.0, 1.0), 26.0) * 0.26 + a * 2.2 * pow(clamp(1.0 - s2 * s2, 0.0, 1.0), 9.0) * 0.40) * clamp(nl * 1.4 + 0.25, 0.0, 1.0) * sun_col * ao * lsh;
	} else if (k != 12) c += F * sun_col * sp * ao * lsh;
	if (k == 5) c *= 0.55;
	if (k != 12 && k != 2 && k != 3 && k != 4) c += around(reflect(-V, N), ro) * F * mix(0.35, 1.0, gl) * ao * (k == 5 ? 1.35 : 1.0) * mix(0.55, 1.0, lsh);
	float fr = pow(1.0 - NV, 3.0), up = clamp(N.y * 0.6 + 0.5, 0.0, 1.0);
	if (k == 13) c += mix(vec3(0.35, 0.12, 0.8), vec3(0.9, 0.35, 0.2), fr) * fr * 0.4 * ao;
	// cloth, skin and fur hold a soft edge of light
	float rk = (k == 12) ? 0.0 : ((k == 3) ? 0.42 : ((k == 4) ? 0.8 : ((k == 1) ? 0.62 : 0.26)));
	c += (sky_col * 0.8 + sun_col * 0.40 * lsh * (0.4 + 0.6 * smoothstep(-0.4, 0.5, nl))) * fr * rk * up * ao * ((k == 4 || k == 3 || k == 1) ? mix(vec3(1.0), a * 2.0, 0.6) : vec3(1.0));
	if (k == 12) {   // eyes: lit but never dark, with wet lights on top; the lid slides down for a blink
		c = a * (0.56 + 0.44 * clamp(L, 0.0, 1.3)); c = mix(c, vec3(1.0, 0.99, 0.96) * (0.92 + 0.25 * clamp(L, 0.0, 1.2)), shine);
		if (blink > 0.0) { float cv = fract(UV.y * 5.3333333), ld = mix(-0.05, 0.86, blink); vec3 lc = s2l(lidc.rgb) * clamp(L, 0.0, 1.4) * 0.92; c = mix(c, lc, smoothstep(-0.7, 0.7, (ld - cv) / max(uw.y * 5.3333, 1e-4))); c = mix(c, vec3(0.05, 0.02, 0.02), smoothstep(0.10, 0.05, abs(cv - ld))); }
	}
	c += a * mt.y * 4.0 * mix(1.0, at.a, lit);
	if (glowk > 1.0 && mt.y > 0.015) { float lk = clamp(glowk - 1.0, 0.0, 1.0); c = mix(c, a * vec3(1.30, 0.70, 0.24) * (0.92 + 0.08 * sin(TIME * 1.7 + wp.x * 2.0 + wp.z)) * (0.80 + 0.35 * abs(N.z)) + mt.y * vec3(1.2, 0.7, 0.3), lk * 0.92); }
	if (dissolve > 0.0) { if (texture(detail, op.xy * 2.0 + op.z).b < dissolve * 1.1) discard; }
	ALBEDO = finish(c, far);
}
