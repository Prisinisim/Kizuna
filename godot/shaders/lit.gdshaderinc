global uniform vec3 sun_dir;
global uniform vec3 sun_col;
global uniform vec3 sky_col;
global uniform vec3 gnd_col;
global uniform vec4 fog_col;
global uniform vec4 lmap_rect;
global uniform sampler2D lmap : repeat_disable, filter_linear;
global uniform vec3 key_pos;
global uniform vec3 key_col;
global uniform float key_fall;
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
	int q0 = int(c + 0.5); int j = (q0 >> 8) & 255; float w = float(q0 & 255) / 255.0;
	for (int i = 0; i < 5; i++) {
		vec4 q = normalize(mix(vec4(0.0, 0.0, 0.0, 1.0), jq[j], w));
		v = jp[j] + qr(q, v - jp[j]); n = qr(q, n);
		w = 1.0; if (par[j] < 0) break; j = par[j];
	}
}
global uniform vec4 see;       // where the player stands; things in front of them turn see-through (w = size, 0 = off)
global uniform vec3 to_cam;
global uniform vec4 lamp_col;  // colour and strength of lamp light
// each place has one painted map: r path, g water, b sun shadow (indoors), a lamp light.
global uniform sampler2D smap : repeat_disable, filter_linear;   // how high the shade reaches (r, 6 = full), room and open sky round the feet (g), soft shade on the ground (b)
global uniform vec4 smap_rect;
global uniform vec4 slope;     // xy: how far shade drifts per step of height, z: 1 where there is such a map, w: how strong drifting cloud shade is
global uniform vec4 wet;       // how wet the land is, how hard it rains, how thick the mist
global uniform float fine;     // 0 plain, 1 good, 2 best
float cloud_shade(vec2 p) {
	if (slope.w <= 0.0) return 1.0;
	float t = TIME * 0.055; vec2 q = p * 0.115 + vec2(t, t * 0.35);
	float c = sin(q.x * 1.7 + 1.3 * sin(q.y * 1.1 + 0.7)) + sin(q.y * 2.1 - 0.9 + 1.1 * sin(q.x * 0.9)) + 0.45 * sin(q.x * 3.7 + q.y * 3.1);
	return 1.0 - slope.w * smoothstep(0.25, 1.35, c);
}
vec3 shade_map(vec2 g) { vec3 s = textureLod(smap, (g - smap_rect.xy) * smap_rect.zw, 0.0).rgb; s.b = smoothstep(0.06, 0.66, s.b); return s; }
// does the sun find this spot? 0 to 1
float sun_on(vec3 wp, float bias) {
	if (slope.z < 0.5) return 1.0;
	vec2 g = wp.xz + slope.xy * wp.y; float y = wp.y + bias;
	if (fine < 1.5) return (1.0 - smoothstep(0.0, 0.30, shade_map(g).r * 6.0 - y)) * cloud_shade(wp.xz);
	float k = 0.05; vec4 h = vec4(shade_map(g + vec2(k, k * 0.4)).r, shade_map(g + vec2(-k * 0.4, k)).r, shade_map(g + vec2(-k, -k * 0.4)).r, shade_map(g + vec2(k * 0.4, -k)).r) * 6.0 - y;
	return dot(1.0 - smoothstep(vec4(0.0), vec4(0.26), h), vec4(0.25)) * cloud_shade(wp.xz);
}
// lamp light (rgb) and sun (a) at the feet
vec4 ground_light(vec3 wp) {
	vec4 m = textureLod(lmap, (wp.xz - lmap_rect.xy) * lmap_rect.zw, 0.0);
	float sun = (slope.z > 0.5) ? (1.0 - shade_map(wp.xz).b * lamp_col.a) * cloud_shade(wp.xz) : 1.0 - min(m.b * 1.7, 1.0) * lamp_col.a;
	return vec4(lamp_col.rgb * m.a, sun);
}
// the light that comes from everywhere: sky above, a bright rim round the horizon, warm light thrown back by the ground
vec3 around(vec3 d, float ro) {
	vec3 rim = mix(sky_col, sun_col * 0.72, 0.34) * 1.12; float e = 0.06 + ro * 0.75;
	vec3 c = mix(rim, sky_col * 1.06, smoothstep(0.0, 0.75, d.y));
	c = mix(gnd_col * 1.05, c, smoothstep(-e, e, d.y));
	return c + sun_col * pow(max(dot(d, sun_dir), 0.0), mix(90.0, 2.5, sqrt(ro))) * mix(1.6, 0.10, sqrt(ro));
}
vec3 soft_light(vec3 N) {
	vec3 c = mix(gnd_col, sky_col, smoothstep(-0.9, 0.9, N.y));
	return c + sun_col * 0.085 * (dot(N, normalize(vec3(sun_dir.x, 0.0, sun_dir.z))) * 0.5 + 0.5);
}
// the paper lantern you carry after dark
vec3 lantern(vec3 p, vec3 N, float wr) {
	if (key_fall < 0.2) return vec3(0.0);
	vec3 d = key_pos - p; float l2 = dot(d, d); return key_col * clamp((dot(N, d * inversesqrt(l2)) + wr) / (1.0 + wr), 0.0, 1.0) / (1.0 + l2 * key_fall);
}
// raise a surface by a height given per dot of the picture
vec3 raise(vec3 N, vec3 p, float h, float much) {
	vec3 dx = dFdx(p), dy = dFdy(p), a = cross(dy, N), b = cross(N, dx); float d = dot(dx, a);
	vec3 g = sign(d) * (dFdx(h) * a + dFdy(h) * b) * much; float dd = max(abs(d), 1e-9);
	g /= max(length(g) / (0.75 * dd), 1.0); return normalize(N * dd - g);
}
float ign(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }
// in photo mode, whatever stands between you and the camera steps aside: 1 stays, 0 gone
global uniform vec4 shot;      // x: photo mode is on, y: how far in front of you things may stand
float stays(mat4 at) {
	if (shot.x <= 0.0) return 1.0;
	vec3 d = at[3].xyz + vec3(0.0, 0.5, 0.0) - see.xyz; float al = dot(d, to_cam), r = length(d - to_cam * al);
	float in_way = smoothstep(0.55, 0.85, al) * (1.0 - smoothstep(0.0, 0.25, r - mix(shot.z, shot.z + 0.8, smoothstep(0.6, 3.0, al))));
	return 1.0 - max(in_way, smoothstep(shot.y - 0.4, shot.y, al)) * shot.x;
}
bool see_cut(vec3 wp, vec2 fc) {
	if (see.w <= 0.0) return false;
	vec3 d = wp - see.xyz; float al = dot(d, to_cam); if (al < (shot.x > 0.0 ? 2.2 : 0.75)) return false;
	float r = length(d - to_cam * al) / see.w; return ign(floor(fc)) > smoothstep(0.55, 1.0, r) * 0.80 + 0.20;
}
// rain darkens what it soaks and makes it shine
void soak(inout vec3 a, inout float gl, float much) { float k = clamp(wet.x * much, 0.0, 1.0); a *= mix(vec3(1.0), vec3(0.66, 0.68, 0.74), k); gl = max(gl, 0.66 * k); }
// drops falling on standing water: how the surface tilts (xy) and where the rings are (z)
vec3 drops(vec2 p, float s) {
	vec3 o = vec3(0.0); p *= s;
	for (int i = 0; i < 2; i++) {
		vec2 id = floor(p), f = p - id; float h = fract(sin(dot(id, vec2(127.1, 311.7)) + float(i) * 17.0) * 43758.5453), t = TIME * (0.85 + 0.4 * h) + h * 9.0, n = floor(t); t -= n;
		float a = fract(h * 57.0 + n * 0.37), b = fract(h * 91.0 + n * 0.71); vec2 d = f - vec2(0.32 + 0.36 * a, 0.32 + 0.36 * b); float l = length(d);
		float w = (l - t * 0.42) * 17.0, r = exp(-w * w) * (1.0 - t) * smoothstep(0.5, 0.4, l); o += vec3(d / max(l, 0.02) * -w * r, r); p = p * 1.31 + 7.3;
	}
	return o * wet.y;
}
// brings strong light back into what a screen can show without washing the colour out
vec3 tone(vec3 c) {
	float pk = max(c.r, max(c.g, c.b)); if (pk < 0.70) return c;
	float d = 0.30, n = 1.0 - d * d / (pk + d - 0.70); c *= n / pk;
	return mix(c, vec3(n), 1.0 - 1.0 / (0.16 * (pk - n) + 1.0));
}
vec3 finish(vec3 c, float dist) {
	c = mix(c, flash.rgb, flash.a);
	c = mix(c, fog_col.rgb, clamp(1.0 - exp(-max(dist - 7.0, 0.0) * fog_col.a), 0.0, 1.0));
	return l2s(clamp(tone(max(c, 0.0)), 0.0, 1.0));
}
