global uniform vec3 sun_dir;
global uniform vec3 sun_col;
global uniform vec3 sky_col;
global uniform vec3 gnd_col;
global uniform vec4 fog_col;
global uniform vec4 lmap_rect;
global uniform sampler2D lmap : repeat_disable, filter_linear;
global uniform vec3 key_pos;
global uniform vec3 key_col;
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform vec4 tint = vec4(1.0);
uniform vec4 flash = vec4(0.0);
uniform vec3 jp[16];
uniform vec4 jq[16];
uniform int par[16];
uniform bool rig = false;
vec3 qr(vec4 q, vec3 v) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
vec3 s2l(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 l2s(vec3 c) { return mix(12.92 * c, 1.055 * pow(max(c, vec3(1e-5)), vec3(0.4166667)) - 0.055, step(vec3(0.0031308), c)); }
// gloss, glow, kind, wind
vec4 unpack(float c) { int q = int(c + 0.5); return vec4(float((q >> 12) & 63) / 63.0, float((q >> 6) & 63) / 63.0, float(q >> 18), float(q & 63) / 63.0); }
void pose(float c, inout vec3 v, inout vec3 n) {
	int q0 = int(c + 0.5); int j = q0 >> 8; float w = float(q0 & 255) / 255.0;
	for (int i = 0; i < 5; i++) {
		vec4 q = normalize(mix(vec4(0.0, 0.0, 0.0, 1.0), jq[j], w));
		v = jp[j] + qr(q, v - jp[j]); n = qr(q, n);
		w = 1.0; if (par[j] < 0) break; j = par[j];
	}
}
global uniform vec4 see;       // where the player stands; things in front of them turn see-through (w = size, 0 = off)
global uniform vec3 to_cam;
global uniform vec4 lamp_col;  // colour and strength of lamp light
// each place has one painted map: r path, g water, b sun shadow, a lamp light. gives lamp light (rgb) and sun (a)
vec4 ground_light(vec3 wp) { vec4 m = textureLod(lmap, (wp.xz - lmap_rect.xy) * lmap_rect.zw, 0.0); return vec4(lamp_col.rgb * m.a, 1.0 - min(m.b * 1.7, 1.0) * lamp_col.a); }
float ign(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }
bool see_cut(vec3 wp, vec2 fc) {
	if (see.w <= 0.0) return false;
	vec3 d = wp - see.xyz; float al = dot(d, to_cam); if (al < 0.75) return false;
	float r = length(d - to_cam * al) / see.w; return ign(floor(fc)) > smoothstep(0.55, 1.0, r) * 0.80 + 0.20;
}
vec3 finish(vec3 c, float dist) {
	c = mix(c, flash.rgb, flash.a);
	c = mix(c, fog_col.rgb, clamp(1.0 - exp(-max(dist - 7.0, 0.0) * fog_col.a), 0.0, 1.0));
	c = c / (1.0 + max(c - 0.62, vec3(0.0)) * 0.62);
	float g = dot(c, vec3(0.3, 0.5, 0.2)); c = mix(vec3(g), c, 1.06);
	return l2s(clamp(c, 0.0, 1.0));
}
