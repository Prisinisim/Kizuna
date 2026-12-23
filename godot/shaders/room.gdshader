shader_type spatial;
render_mode unshaded;
#include "res://shaders/lit.gdshaderinc"
// floors and walls indoors: 0 boards, 1 straw mats, 2 plaster and beams, 3 stone, 5 hot spring water
uniform sampler2D nz : filter_linear_mipmap, repeat_enable;
uniform int kind = 0;
uniform vec4 box = vec4(0.0, 0.0, 12.0, 9.0);   // the room, for soft shade in its corners
uniform vec3 paint = vec3(0.96, 0.90, 0.78);
uniform float span = 2.0;
uniform float high = 2.4;
uniform float orig = 0.0;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
float line(float x, float w) { return smoothstep(0.0, w, min(fract(x), 1.0 - fract(x))); }
void fragment() {
	vec3 a; float gl = 0.10; vec2 p = wp.xz; vec3 N = normalize(wn);
	if (kind == 0 || kind == 1) {
		if (kind == 0) {
			float b = floor(p.y / 0.34), off = fract(sin(b * 12.9) * 43.7) * 3.0; float id = b + floor((p.x + off) / 2.6) * 7.0;
			float g = texture(nz, vec2(p.x * 0.10 + id * 0.17, p.y * 1.15 + id * 0.31)).r * 0.6 + texture(nz, vec2(p.x * 0.4, p.y * 5.0)).g * 0.4;
			a = mix(vec3(0.40, 0.19, 0.08), vec3(0.66, 0.36, 0.17), g) * (0.82 + 0.34 * fract(sin(id * 7.7) * 91.3));
			a *= mix(0.35, 1.0, line(p.y / 0.34, 0.07)) * mix(0.5, 1.0, line((p.x + off) / 2.6, 0.010)); gl = 0.35;
		} else {
			vec2 c = floor(p / vec2(2.0, 1.0)); bool turn = mod(c.x + floor(p.y / 2.0), 2.0) > 0.5; vec2 q = turn ? p.yx : p; vec2 u = q / vec2(2.0, 1.0);
			float w = texture(nz, vec2(q.x * 0.35, q.y * 7.0)).g * 0.5 + texture(nz, q * 0.4).r * 0.5; a = mix(vec3(0.42, 0.38, 0.14), vec3(0.68, 0.60, 0.28), w);
			a *= 0.90 + 0.10 * step(0.5, fract(q.y * 22.0)); float e = abs(fract(u.y) - 0.5) * 2.0; a = mix(a, vec3(0.05, 0.10, 0.07), smoothstep(0.90, 0.92, e)); a *= mix(0.6, 1.0, line(u.x, 0.008));
		}
		vec2 e = min(p - box.xy, box.zw - p); float ed = min(min(e.x, e.y * 0.7), box.w - p.y + 4.0); a *= mix(0.55, 1.0, smoothstep(0.0, 1.3, ed));
	} else if (kind == 2) {
		float g = texture(nz, wp.xy * 0.35 + wp.z).r; a = s2l(paint) * (0.90 + 0.16 * g); gl = 0.0;
		float x = (abs(N.x) > 0.5) ? wp.z : wp.x; float u = x - orig; float dp = min(fract(u / span), 1.0 - fract(u / span)) * span;
		float wd = max(1.0 - smoothstep(0.075, 0.085, dp), max(max(step(high - 0.20, wp.y), step(wp.y, 0.20)), step(abs(wp.y - 1.02), 0.05)));
		vec2 gv = (dp < 0.085 && wp.y < high - 0.20) ? vec2(x * 1.3, wp.y * 0.10) : vec2(x * 0.10, wp.y * 1.3);
		vec3 wood = mix(s2l(vec3(0.36, 0.20, 0.12)), s2l(vec3(0.53, 0.32, 0.19)), smoothstep(0.25, 0.75, texture(nz, gv).r));
		float under = wp.y < 1.02 ? 1.0 : 0.0; a = mix(a, a * vec3(0.90, 0.80, 0.70), under);
		a *= 1.0 - 0.35 * (1.0 - smoothstep(0.08, 0.20, dp)) - 0.30 * smoothstep(high - 0.46, high - 0.20, wp.y);
		a = mix(a, wood, wd); if (N.y > 0.5 || (N.z > 0.5 && (wp.x < box.x || wp.x > box.z))) a = s2l(vec3(0.36, 0.21, 0.14)) * (0.8 + 0.4 * texture(nz, wp.xz * vec2(0.6, 2.0)).g);
		a *= mix(0.60, 1.0, smoothstep(0.0, 0.6, wp.y));
	} else if (kind == 5) {
		vec2 q = p * 0.55; float t = TIME * 0.05; float n1 = texture(nz, q + vec2(t, t * 0.6)).r, n2 = texture(nz, q * 1.7 - vec2(t * 0.8, t)).g;
		vec2 e = min(p - box.xy, box.zw - p); float ed = smoothstep(0.0, 1.1, min(e.x, e.y) + (n1 - 0.5) * 0.35);
		a = mix(vec3(0.52, 0.80, 0.76), vec3(0.16, 0.55, 0.60), ed); a = mix(a, vec3(0.85, 0.96, 0.94), 0.5 * smoothstep(0.62, 0.80, n1 * 0.6 + n2 * 0.5));
		N = normalize(vec3((n1 - 0.5) * 0.5, 1.0, (n2 - 0.5) * 0.5)); gl = 0.9; a *= 0.80;
	} else {
		vec2 q = p / 0.62; q.x += 0.5 * mod(floor(q.y), 2.0); float id = dot(floor(q), vec2(1.0, 7.3)); float g = texture(nz, p * 0.6).r; a = mix(vec3(0.26, 0.25, 0.23), vec3(0.50, 0.48, 0.43), g) * (0.85 + 0.3 * fract(sin(id) * 43758.5));
		a *= mix(0.45, 1.0, line(q.x, 0.05) * line(q.y, 0.05)); gl = 0.25;
		vec2 e = min(p - box.xy, box.zw - p); a *= mix(0.6, 1.0, smoothstep(0.0, 1.2, min(e.x, e.y)));
	}
	vec4 lm = ground_light(wp); vec3 V = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 L = mix(gnd_col, sky_col, N.y * 0.5 + 0.5) + sun_col * clamp((dot(N, sun_dir) + 0.1) / 1.1, 0.0, 1.0) * lm.a + lm.rgb + sun_col * 1.1 * textureLod(lmap, (wp.xz - lmap_rect.xy) * lmap_rect.zw, 0.0).g * step(0.5, N.y);
	vec3 c = a * L; float fr = pow(1.0 - clamp(dot(N, V), 0.0, 1.0), 3.0); c += (sky_col * fr * 0.8 + sun_col * pow(max(dot(N, normalize(sun_dir + V)), 0.0), 40.0) * 0.5) * gl * step(0.5, N.y);
	ALBEDO = finish(c, length(CAMERA_POSITION_WORLD - wp));
}
