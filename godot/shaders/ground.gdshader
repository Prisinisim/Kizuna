shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/lit.gdshaderinc"
// the land: grass, soft dirt roads and water, from one small painted map per place
uniform sampler2D nz : filter_linear_mipmap, repeat_enable;
uniform vec3 grass_a = vec3(0.33, 0.55, 0.20);
uniform vec3 grass_b = vec3(0.47, 0.68, 0.27);
uniform vec3 dirt_a = vec3(0.71, 0.58, 0.40);
uniform vec3 dirt_b = vec3(0.87, 0.76, 0.57);
uniform vec3 sand = vec3(0.95, 0.87, 0.66);
uniform vec3 sea_a = vec3(0.36, 0.84, 0.82);
uniform vec3 sea_b = vec3(0.06, 0.42, 0.68);
uniform vec4 farc = vec4(0.0);   // what far ground fades into (a = how much)
uniform sampler2D wild : filter_linear, repeat_disable;
uniform vec4 wild_rect = vec4(0.0);
uniform vec3 wild_a = vec3(0.07, 0.27, 0.25);
uniform vec3 wild_b = vec3(0.12, 0.38, 0.33);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz; vec4 m = texture(lmap, (p - lmap_rect.xy) * lmap_rect.zw);
	vec4 n1 = texture(nz, p * 0.071), n2 = texture(nz, p * 0.31 + 0.3), n3 = texture(nz, p * 0.93);
	float sh = clamp(m.b * 1.7, 0.0, 1.0), sun = 1.0 - sh * lamp_col.a; vec3 V = normalize(CAMERA_POSITION_WORLD - wp);
	// grass
	float g = n1.r * 0.6 + n2.r * 0.4; vec3 a = mix(s2l(grass_a), s2l(grass_b), smoothstep(0.25, 0.8, g)); a *= 0.80 + 0.40 * n3.g;
	// wild grass country: dark, blue-green ground with a pale worn rim
	float wl = texture(wild, (p - wild_rect.xy) * wild_rect.zw).r + (n2.r - 0.5) * 0.20 + (n3.g - 0.5) * 0.14;
	a = mix(a, a * 0.62, smoothstep(0.14, 0.40, wl)); a = mix(a, mix(s2l(wild_a), s2l(wild_b), g) * (0.8 + 0.4 * n3.g), smoothstep(0.42, 0.52, wl));
	// road, its edge broken up by the grass
	float pe = m.r + (n2.r - 0.5) * 0.34 + (n3.g - 0.5) * 0.30, pw = smoothstep(0.44, 0.54, pe);
	vec3 d = mix(s2l(dirt_a), s2l(dirt_b), smoothstep(0.2, 0.85, n2.g * 0.5 + n1.r * 0.5)) * (0.92 + 0.16 * n3.g); d = mix(d, vec3(0.66, 0.57, 0.44) * (0.8 + 0.4 * n3.b), step(0.34, n3.b) * 0.30 * smoothstep(0.5, 0.75, pe));
	d *= mix(0.72, 1.0, smoothstep(0.48, 0.72, pe)); a = mix(a * mix(1.0, 0.82, smoothstep(0.28, 0.44, pe)), d, pw);
	// shore and water
	float w = m.g + (n2.r - 0.5) * 0.045; a = mix(a, s2l(sand) * (0.86 + 0.24 * n3.g), smoothstep(0.425, 0.455, w)); a *= mix(1.0, 0.78, smoothstep(0.47, 0.492, w));
	vec3 L = sky_col * vec3(1.0 - 0.46 * sh, 1.0 - 0.38 * sh, 1.0 - 0.28 * sh) + sun_col * clamp((sun_dir.y + 0.12) / 1.12, 0.0, 1.0) * sun + m.a * lamp_col.rgb;
	float wet = smoothstep(0.490, 0.500, w); vec3 c = a * L;
	if (wet > 0.0) {
		float t = TIME * 0.035; vec2 q = p + (texture(nz, p * 0.23 + t).rg - 0.5) * 0.22;
		float ca = min(texture(nz, q * 0.22 + vec2(t, t * 0.6)).a, texture(nz, q * 0.19 - vec2(t * 0.7, t)).a);
		float dp = clamp((w - 0.5) * 3.4, 0.0, 1.0); vec3 s = mix(s2l(sea_a), s2l(sea_b), smoothstep(0.0, 0.85, dp));
		s = mix(s, s2l(sand) * 0.9, (1.0 - smoothstep(0.0, 0.16, dp)) * 0.55); s *= mix(0.62, 1.0, sun);
		s += vec3(0.75, 0.95, 0.95) * ca * 0.42 * (1.0 - dp * 0.55) * sun;
		float wv = sin((w - 0.5) * 95.0 - TIME * 1.1 + n1.r * 9.0); float foam = smoothstep(0.55, 0.95, wv) * (1.0 - smoothstep(0.02, 0.10, w - 0.5)) * smoothstep(0.30, 0.6, n2.g);
		foam = max(foam, 1.0 - smoothstep(0.0, 0.010 + 0.006 * sin(TIME * 0.9 + p.x), w - 0.498)); s = mix(s, vec3(1.0), foam * 0.72);
		vec2 r = texture(nz, p * 0.42 + vec2(t * 1.7, -t), 1.5).rg - texture(nz, p * 0.37 - vec2(t, t * 1.4), 1.5).rg; float wd = length(CAMERA_POSITION_WORLD - wp); r = r / (1.0 + wd * wd * 0.018) + (texture(nz, p * vec2(0.045, 0.16) + vec2(t * 0.5, -t * 0.7), 1.0).rg - 0.5) * 0.35 * smoothstep(5.0, 14.0, wd); vec3 N = normalize(vec3(r.x * 0.5, 1.0, r.y * 0.5));
		float fr = pow(1.0 - clamp(dot(N, V), 0.0, 1.0), 3.0); s = mix(s, sky_col * 1.5, fr * 0.5); s += sun_col * pow(max(dot(N, normalize(sun_dir + V)), 0.0), 260.0) * 1.3 * sun;
		c = mix(c, s * (sky_col * 0.55 + sun_col * 0.62) + m.a * lamp_col.rgb * 0.25, wet);
	}
	float fd = length(CAMERA_POSITION_WORLD - wp);
	ALBEDO = mix(finish(c, fd), farc.rgb, farc.a * smoothstep(14.0, 31.0, fd));
}
