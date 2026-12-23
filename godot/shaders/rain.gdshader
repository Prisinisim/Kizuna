shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/lit.gdshaderinc"
// falling rain. each streak keeps its own spot in a box that follows the eye. COLOR = random, UV = corner, UV2.x: 0 a streak, 1 a splash
uniform vec3 mid = vec3(0.0);
uniform vec3 box = vec3(20.0, 9.0, 18.0);
uniform vec3 fall = vec3(-1.9, -12.5, 0.5);
uniform float ground = 0.02;
varying flat vec2 k;    // how strong, splash or not
varying flat float age;
varying vec3 cc;
float h1(float n) { return fract(sin(n * 91.17) * 43758.5453); }
void vertex() {
	float on = step(COLOR.a, wet.y); k = vec2(on, UV2.x); age = 0.0; vec3 p;
	vec3 o = vec3(mid.x, 0.0, mid.z) - vec3(box.x * 0.5, 0.0, box.z * 0.5);
	if (UV2.x < 0.5) {
		vec3 v = fall * (0.86 + 0.28 * COLOR.b); p = COLOR.rgb * box + v * TIME; p = o + mod(p - o, box);
		vec3 d = normalize(v), side = normalize(cross(d, CAMERA_POSITION_WORLD - p)); float l = 0.42 + 0.34 * COLOR.r;
		float far = length(CAMERA_POSITION_WORLD - p); k.x *= smoothstep(1.2, 3.2, far) * smoothstep(-0.1, 0.4, p.y);
		p += d * (UV.y - 0.5) * l + side * (UV.x - 0.5) * (0.012 + 0.0021 * far);
	} else {
		float t = TIME * (1.7 + COLOR.b) + COLOR.r * 17.0, n = floor(t); age = fract(t); vec2 r = vec2(h1(n + COLOR.r * 311.0), h1(n * 1.7 + COLOR.g * 173.0));
		p = vec3(r.x * box.x, ground, r.y * box.z); p.xz = o.xz + mod(p.xz - o.xz, box.xz);
		float s = 0.17 + 0.08 * COLOR.b; p += (INV_VIEW_MATRIX[0].xyz * (UV.x - 0.5) + vec3(0.0, 1.0, 0.0) * UV.y * 0.8) * s;
	}
	cc = (sky_col * 0.95 + sun_col * 0.45) * vec3(0.95, 1.02, 1.08) + 0.05 + lantern(p, vec3(0.0, 1.0, 0.0), 1.0) * 0.6;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float al;
	if (k.y < 0.5) al = (1.0 - abs(UV.x - 0.5) * 2.0) * smoothstep(0.0, 0.5, UV.y) * smoothstep(1.0, 0.85, UV.y) * 0.62;
	else {   // a little crown of drops
		vec2 q = vec2((UV.x - 0.5) * 2.0, UV.y); float t = age * 1.6; al = 0.0;
		if (t < 1.0) {
			for (int i = 0; i < 3; i++) { float a = float(i) - 1.0; vec2 c = vec2(a * 0.62 * t, (1.5 - 0.3 * abs(a)) * t * (1.0 - t) * 1.5 + 0.05); al = max(al, smoothstep(0.13, 0.05, length((q - c) * vec2(1.0, 1.0)))); }
			al = max(al, smoothstep(0.10, 0.0, abs(length(q * vec2(1.0, 2.6)) - 0.75 * t)) * 0.7) * (1.0 - t) * 0.8;
		}
	}
	al *= k.x; if (al < 0.01) discard;
	ALBEDO = l2s(clamp(tone(cc), 0.0, 1.0)); ALPHA = al;
}
