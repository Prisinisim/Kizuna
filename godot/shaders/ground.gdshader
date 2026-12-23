shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/lit.gdshaderinc"
// the land: grass, soft dirt roads and water, from one small painted map per place
uniform sampler2D pools : filter_linear, repeat_enable;
uniform sampler2D nz : filter_linear_mipmap, repeat_enable;
uniform vec3 grass_a = vec3(0.33, 0.55, 0.20);
uniform vec3 grass_b = vec3(0.47, 0.68, 0.27);
uniform vec3 dirt_a = vec3(0.71, 0.58, 0.40);
uniform vec3 dirt_b = vec3(0.87, 0.76, 0.57);
uniform vec3 sand = vec3(0.95, 0.87, 0.66);
uniform vec3 sea_a = vec3(0.36, 0.84, 0.82);
uniform vec3 sea_b = vec3(0.06, 0.42, 0.68);
uniform vec4 farc = vec4(0.0);   // what far ground fades into (a = how much)
uniform sampler2D wild : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D mirror : filter_linear, repeat_disable, hint_default_black;   // the world upside down, for the water
uniform float mirrored = 0.0;
uniform vec4 wild_rect = vec4(0.0);
uniform vec3 wild_a = vec3(0.07, 0.27, 0.25);
uniform vec3 wild_b = vec3(0.12, 0.38, 0.33);
uniform vec4 rip_a = vec4(0.0);  // someone swimming: x, z, how deep, how wide
uniform vec4 rip_b = vec4(0.0);
uniform float seen = 0.0;        // how far the moonlit trails have opened
varying vec3 wp;
float hole(vec2 p) { return textureLod(wild, (p - wild_rect.xy) * wild_rect.zw, 0.0).g + (textureLod(nz, p * 0.31 + 0.3, 1.0).r - 0.5) * 0.34; }
float ripple(vec2 p, vec4 k) {
	vec2 d = p - k.xy; d.y *= 1.15; float r = length(d), a = atan(d.y, d.x);
	float col = 1.0 - smoothstep(0.0, 0.055, abs(r - k.w - 0.02 * sin(a * 5.0 + TIME * 3.0)));
	float rings = smoothstep(0.72, 1.0, sin(r * 15.0 - TIME * 5.0)) * smoothstep(1.35, 0.35, r) * step(k.w, r) * 0.55;
	return max(col, rings) * k.z;
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz; vec4 m = texture(lmap, (p - lmap_rect.xy) * lmap_rect.zw);
	vec4 n1 = texture(nz, p * 0.071), n2 = texture(nz, p * 0.31 + 0.3), n3 = texture(nz, p * 0.93);
	vec3 sm = vec3(0.0, 1.0, 0.0); float cl0 = cloud_shade(p), sh = clamp(m.b * 1.7, 0.0, 1.0);
	if (slope.z > 0.5) { sm = shade_map(p); sh = sm.b; }
	sh = 1.0 - (1.0 - sh) * cl0; float sun = 1.0 - sh * lamp_col.a; vec3 V = normalize(CAMERA_POSITION_WORLD - wp);
	// little humps and dips: lit on the side that looks at the sun
	float fdd = length(CAMERA_POSITION_WORLD - wp), nr = smoothstep(26.0, 9.0, fdd); float rel = 0.0;
	if (fine > 0.5) { vec2 so = normalize(sun_dir.xz) * 0.055; vec4 q2 = texture(nz, (p + so) * 0.31 + 0.3), q3 = texture(nz, (p + so * 0.45) * 0.93); rel = ((n2.r - q2.r) * 1.2 + (n3.g - q3.g) * 0.7) * nr; }
	// grass
	float g = n1.r * 0.6 + n2.r * 0.4; vec3 a = mix(s2l(grass_a), s2l(grass_b), smoothstep(0.25, 0.8, g)); a *= 0.80 + 0.40 * n3.g;
	// wild grass country: dark, blue-green ground with a pale worn rim
	vec3 wm = texture(wild, (p - wild_rect.xy) * wild_rect.zw).rgb;
	float wl = wm.r + (n2.r - 0.5) * 0.20 + (n3.g - 0.5) * 0.14;
	a = mix(a, a * 0.62, smoothstep(0.14, 0.40, wl)); a = mix(a, mix(s2l(wild_a), s2l(wild_b), g) * (0.8 + 0.4 * n3.g), smoothstep(0.42, 0.52, wl));
	// road, its edge broken up by the grass
	float pe = m.r + (n2.r - 0.5) * 0.34 + (n3.g - 0.5) * 0.30, pw = smoothstep(0.44, 0.54, pe);
	vec3 d = mix(s2l(dirt_a), s2l(dirt_b), smoothstep(0.2, 0.85, n2.g * 0.5 + n1.r * 0.5)) * (0.92 + 0.16 * n3.g); d = mix(d, vec3(0.66, 0.57, 0.44) * (0.8 + 0.4 * n3.b), step(0.34, n3.b) * 0.30 * smoothstep(0.5, 0.75, pe));
	d *= mix(0.72, 1.0, smoothstep(0.48, 0.72, pe)); a = mix(a * mix(1.0, 0.82, smoothstep(0.28, 0.44, pe)), d, pw);
	// shore and water
	float w = m.g + (n2.r - 0.5) * 0.045; a = mix(a, s2l(sand) * (0.86 + 0.24 * n3.g), smoothstep(0.425, 0.455, w)); a *= mix(1.0, 0.78, smoothstep(0.47, 0.492, w));
	// after rain: darker earth, and puddles standing in the low spots
	float pud = 0.0; vec3 ring = vec3(0.0);
	if (wet.x > 0.0) {
		float lowsp = textureLod(pools, p * 0.074 + 0.17, 0.0).r + (n2.g - 0.5) * 0.028;
		pud = smoothstep(0.0, 0.035, lowsp - mix(1.0, 0.76, wet.x) - (1.0 - smoothstep(0.50, 0.85, m.r)) * 0.6) * (1.0 - smoothstep(0.40, 0.44, w)) * (1.0 - smoothstep(0.2, 0.5, wm.g));
		a *= mix(vec3(1.0), mix(vec3(0.62, 0.68, 0.66), vec3(0.54, 0.53, 0.56), pw), wet.x); a *= 1.0 - 0.30 * smoothstep(0.60, 0.77, lowsp) * pw * wet.x; if (wet.y > 0.0) ring = drops(p, 2.6);
	}
	// the road lies a little lower than the grass: its near edge catches light, the other falls into shade
	float dug = 0.0; if (fine > 0.5) { vec2 so = normalize(sun_dir.xz) * 0.11; float pe2 = texture(lmap, (p + so - lmap_rect.xy) * lmap_rect.zw).r + (n2.r - 0.5) * 0.34 + (n3.g - 0.5) * 0.30; dug = clamp((pe - pe2) * 2.2, -1.0, 1.0) * smoothstep(0.30, 0.48, pe) * (1.0 - smoothstep(0.62, 0.90, pe)); }
	float ndl = clamp(((sun_dir.y + 0.12) / 1.12) * (1.0 + rel * mix(1.25, 0.55, pw) + dug * 0.42), 0.0, 1.6);
	vec3 L = sky_col * vec3(1.0 - 0.46 * sh, 1.0 - 0.36 * sh, 1.0 - 0.16 * sh) * sm.g + sun_col * ndl * sun * 1.04 + m.a * lamp_col.rgb + lantern(wp, vec3(0.0, 1.0, 0.0), 0.35);
	float wet_ = smoothstep(0.490, 0.500, w); vec3 c = a * L;
	if (wet_ > 0.0) {
		float t = TIME * 0.035; vec2 q = p + (texture(nz, p * 0.23 + t).rg - 0.5) * 0.22;
		float ca = min(texture(nz, q * 0.22 + vec2(t, t * 0.6)).a, texture(nz, q * 0.19 - vec2(t * 0.7, t)).a);
		float dp = clamp((w - 0.5) * 3.4, 0.0, 1.0); vec3 s = mix(s2l(sea_a), s2l(sea_b), smoothstep(0.0, 0.85, dp));
		s = mix(s, s2l(sand) * 0.9, (1.0 - smoothstep(0.0, 0.16, dp)) * 0.55); s *= mix(0.62, 1.0, sun);
		s += vec3(0.75, 0.95, 0.95) * ca * 0.42 * (1.0 - dp * 0.55) * sun;
		float wv = sin((w - 0.5) * 95.0 - TIME * 1.1 + n1.r * 9.0); float foam = smoothstep(0.55, 0.95, wv) * (1.0 - smoothstep(0.02, 0.10, w - 0.5)) * smoothstep(0.30, 0.6, n2.g);
		foam = max(foam, max(ripple(p, rip_a), ripple(p, rip_b)));
		foam = max(foam, 1.0 - smoothstep(0.0, 0.010 + 0.006 * sin(TIME * 0.9 + p.x), w - 0.498)); s = mix(s, vec3(1.0), foam * 0.72);
		vec2 r = texture(nz, p * 0.42 + vec2(t * 1.7, -t), 1.5).rg - texture(nz, p * 0.37 - vec2(t, t * 1.4), 1.5).rg; float wd = length(CAMERA_POSITION_WORLD - wp); r = r / (1.0 + wd * wd * 0.018) + (texture(nz, p * vec2(0.045, 0.16) + vec2(t * 0.5, -t * 0.7), 1.0).rg - 0.5) * 0.35 * smoothstep(5.0, 14.0, wd); vec3 N = normalize(vec3(r.x * 0.5, 1.0, r.y * 0.5));
		float fr = 0.10 + 0.90 * pow(1.0 - clamp(dot(N, V), 0.0, 1.0), 3.0); vec3 rs = around(reflect(-V, N), 0.25) * 1.15; float rk = fr * 0.62;
		if (mirrored > 0.0) { vec2 mu = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + N.xz * vec2(0.040, 0.060); vec4 mi = texture(mirror, mu); mi.rgb = s2l(mi.rgb); rs = mix(rs, mi.rgb, mi.a * mirrored); rk = mix(rk, 0.70, mi.a * mirrored * smoothstep(0.03, 0.16, dp)); }
		s = mix(s, rs / max(sky_col * 0.55 + sun_col * 0.62, vec3(0.05)), rk); s += sun_col * pow(max(dot(N, normalize(sun_dir + V)), 0.0), 260.0) * 2.2 * sun;
		float moon = 1.0 - smoothstep(0.38, 0.55, sky_col.r / max(sky_col.b, 0.01)); s = mix(s, vec3(dot(s, vec3(0.3, 0.6, 0.1))) * vec3(0.72, 1.0, 0.92), moon * 0.52) * (1.0 - 0.18 * moon) + vec3(0.42, 0.56, 0.62) * moon * smoothstep(0.30, 0.62, ca) * 0.55;
		c *= mix(1.0, 0.80, smoothstep(0.452, 0.485, w)); c = mix(c, s * (sky_col * 0.55 + sun_col * 0.62) + m.a * lamp_col.rgb * 0.25, wet_);
	}
	if (wet.x > 0.0) {
		vec3 Nw = normalize(vec3(ring.x * 0.55, 1.0, ring.y * 0.55)); float fw = 0.10 + 0.90 * pow(1.0 - clamp(dot(Nw, V), 0.0, 1.0), 3.0);
		vec3 rf = around(reflect(-V, Nw), 0.06) * 1.05 + m.a * lamp_col.rgb * 0.35;
		if (mirrored > 0.0) { vec2 mu = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + Nw.xz * vec2(0.05, 0.07); vec4 mi = texture(mirror, mu); mi.rgb = s2l(mi.rgb); rf = mix(rf, mi.rgb, mi.a * mirrored); fw = mix(fw, 0.66, mi.a * mirrored * 0.8); }
		vec3 bed = s2l(dirt_a) * vec3(0.20, 0.27, 0.36) * L; vec3 blue = rf * vec3(0.62, 0.92, 1.22); float sheen = textureLod(pools, p * 0.09 + Nw.xz * 0.05 + TIME * 0.006, 0.0).g;
		c = mix(c, bed + blue * (0.16 + 0.55 * fw) * mix(0.35, 1.0, sheen) + rf * smoothstep(0.80, 0.90, sheen) * 0.30, pud); c += rf * 0.40 * smoothstep(0.25, 0.6, pud) * smoothstep(0.98, 0.7, pud); c += rf * 0.055 * wet.x * (1.0 - pud) * (1.0 - wet_) * smoothstep(0.35, 0.8, n3.g) * pw;
		c += (sky_col * 0.6 + sun_col * 0.3) * ring.z * mix(0.10, 0.42, max(pud, wet_)) * nr;
	}
	// a trail only the moon rabbit sees
	float vt = smoothstep(0.30, 0.75, wm.b + (n2.r - 0.5) * 0.35) * seen;
	vec3 mp = mix(s2l(dirt_a), s2l(dirt_b), smoothstep(0.2, 0.85, n2.g * 0.5 + n1.r * 0.5)) * (0.86 + 0.28 * n3.g) * vec3(0.70, 0.82, 1.16) * L * 0.86;
	mp += vec3(0.16, 0.26, 0.50) * (0.30 + 0.16 * sin(TIME * 1.6 + p.x * 1.4 + p.y * 1.1)) * smoothstep(0.5, 0.95, vt);
	c = mix(c * mix(1.0, 0.72, smoothstep(0.02, 0.25, vt)), mp, smoothstep(0.30, 0.62, vt));
	// where the ground falls away: rock walls going down into a sea of cloud
	float hl = wm.g + (textureLod(nz, p * 0.31 + 0.3, 1.0).r - 0.5) * 0.34;
	if (hl > 0.30) {
		vec3 rim = mix(s2l(vec3(0.72, 0.68, 0.58)), s2l(vec3(0.90, 0.86, 0.74)), n3.g) * L;
		c = mix(c, rim, smoothstep(0.34, 0.42, hl + (n3.g - 0.5) * 0.10) * 0.9);
		if (hl > 0.5) {
			vec2 go = -V.xz / max(V.y, 0.2); float d0 = 0.0, d1 = 0.0, h0 = hl, h1 = hl; bool hit = false;
			for (int i = 1; i < 15; i++) {
				d1 = 0.045 * float(i * i) * 0.55 + 0.03 * float(i); h1 = hole(p + go * d1);
				if (h1 < 0.5) { hit = true; break; }
				d0 = d1; h0 = h1;
			}
			vec3 mistc = mix(vec3(0.62, 0.76, 0.90), vec3(0.90, 0.95, 1.0), 0.5) * (sky_col * 0.85 + sun_col * 0.42);
			if (hit) {
				float dw = mix(d0, d1, clamp((h0 - 0.5) / max(h0 - h1, 0.001), 0.0, 1.0)); vec2 q = p + go * dw;
				vec2 e = vec2(0.10, 0.0); vec2 gr = vec2(hole(q + e.xy) - hole(q - e.xy), hole(q + e.yx) - hole(q - e.yx)); vec3 N = normalize(vec3(gr.x, 0.12, gr.y));
				float along = q.x + q.y * 0.8; vec4 r1 = textureLod(nz, vec2(along * 0.16, dw * 0.34), 0.0), r2 = textureLod(nz, vec2(along * 0.55, dw * 0.9 + 0.4), 0.0);
				float band = fract(dw * 1.55 + r1.r * 0.85); vec3 rk = mix(s2l(vec3(0.50, 0.42, 0.36)), s2l(vec3(0.76, 0.66, 0.53)), smoothstep(0.1, 0.55, band) * (1.0 - smoothstep(0.86, 1.0, band)));
				rk *= 0.72 + 0.56 * r2.g; rk = mix(rk, s2l(vec3(0.36, 0.26, 0.18)), 1.0 - smoothstep(0.10, 0.26, dw + (r2.r - 0.5) * 0.16));
				rk = mix(rk, s2l(grass_a) * 0.8, 1.0 - smoothstep(0.05, 0.13, dw + (r2.g - 0.5) * 0.12));
				vec3 wl3 = sky_col * 0.85 + sun_col * max(dot(N, sun_dir), 0.0) * 0.95 + gnd_col * 0.25;
				c = mix(rk * wl3, mistc, smoothstep(1.1, 4.6, dw));
			} else {
				vec2 q = p + go * 5.2; float tc = TIME * 0.012;
				float cl = textureLod(nz, q * 0.055 + vec2(tc, tc * 0.4), 0.0).r * 0.62 + textureLod(nz, q * 0.17 - vec2(tc * 1.3, 0.0), 0.0).r * 0.38;
				float cs = textureLod(nz, (q - sun_dir.xz * 0.9) * 0.055 + vec2(tc, tc * 0.4), 0.0).r * 0.62 + textureLod(nz, (q - sun_dir.xz * 0.9) * 0.17 - vec2(tc * 1.3, 0.0), 0.0).r * 0.38;
				float puff = smoothstep(0.40, 0.60, cl); vec3 deep = vec3(0.26, 0.50, 0.74) * (sky_col * 0.9 + sun_col * 0.35);
				c = mix(deep, mistc * (0.92 + 1.1 * clamp(cl - cs, -0.12, 0.16)), 0.35 + 0.65 * puff);
			}
			c *= mix(0.72, 1.0, smoothstep(0.50, 0.60, hl));
		}
	}
	float fd = length(CAMERA_POSITION_WORLD - wp);
	ALBEDO = mix(finish(c, fd), farc.rgb, farc.a * smoothstep(14.0, 31.0, fd));
}
