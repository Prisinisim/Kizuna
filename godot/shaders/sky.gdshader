shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// a painted sky: soft gradient, drifting clouds and ridges of far hills
uniform sampler2D nz : filter_linear_mipmap, repeat_enable;
uniform vec3 up = vec3(0.36, 0.62, 0.86);
uniform vec3 lowc = vec3(0.86, 0.93, 0.96);
uniform vec3 hill_a = vec3(0.62, 0.74, 0.86);
uniform vec3 hill_b = vec3(0.46, 0.66, 0.62);
uniform float hills = 1.0;
uniform float clouds = 0.6;
uniform float horizon = 0.30;
uniform float asp = 1.78;
uniform vec3 wood = vec3(0.4, 0.6, 0.3);
uniform vec3 farc = vec3(0.5, 0.7, 0.4);
uniform float trees = 1.0;
uniform float dim = 1.0;
uniform vec4 orb = vec4(0.0);   // sun or moon: where, how big, how bright
uniform vec3 orbc = vec3(1.0);
uniform float stars = 0.0;
uniform float cover = 0.0;   // rain cloud or mist
uniform float pan = 0.0;     // looking round: how far the far land has slid by
uniform float bow = 0.0;     // a rainbow after rain
varying vec2 uv;
void vertex() { uv = UV; }
float ridge(float x, float s) { return 0.5 + 0.23 * sin(x * 3.1 + s) + 0.15 * sin(x * 6.7 + s * 2.3) + 0.07 * sin(x * 14.9 + s * 5.1) + 0.03 * sin(x * 31.0 + s * 3.0); }
float cloud(vec2 q) { return texture(nz, q).r * 0.55 + texture(nz, q * 2.3 + 0.37).r * 0.28 + texture(nz, q * 5.1 + 0.11).r * 0.17; }
void fragment() {
	vec2 p = vec2((uv.x - 0.5) * asp + pan, 1.0 - uv.y - horizon);
	vec3 c = mix(lowc, up, smoothstep(0.0, 0.62, p.y));
	if (stars > 0.0) {
		vec2 g = p * 26.0, id = floor(g); float h = fract(sin(dot(id, vec2(127.1, 311.7))) * 43758.5); vec2 o = vec2(fract(h * 57.3), fract(h * 91.7)) * 0.7 + 0.15;
		float d = length(fract(g) - o); c += vec3(0.95, 0.95, 1.0) * step(0.55, h) * smoothstep(0.055 + 0.05 * fract(h * 13.0), 0.0, d) * (0.65 + 0.35 * sin(TIME * (1.0 + h * 2.0) + h * 40.0)) * smoothstep(0.02, 0.25, p.y);
	}
	if (orb.w > 0.0) {
		float d = length(p - orb.xy); float face = smoothstep(orb.z, orb.z - 0.004, d);
		c += orbc * orb.w * (0.40 * exp(-d * 7.0) + 0.22 * exp(-d * 2.4)) * (1.0 - c * 0.5); c = mix(c, orbc * (1.0 - 0.10 * stars * smoothstep(0.45, 0.62, texture(nz, (p - orb.xy) * 4.0 + 0.3).r)), face * orb.w);
	}
	float cl = cloud(vec2(p.x * 0.16 + TIME * 0.0012, p.y * 0.42 + 0.2));
	float th = smoothstep(0.50, 0.66, cl); float lit = smoothstep(0.0, 0.10, cloud(vec2(p.x * 0.16 + TIME * 0.0012 + 0.006, p.y * 0.42 + 0.225)) - cl + 0.05);
	c = mix(c, mix(mix(lowc, up, 0.35), vec3(1.0), 0.45 + 0.5 * lit), th * clouds * (1.0 - cover) * smoothstep(0.03, 0.25, p.y));
	if (cover > 0.0) { float b = cloud(vec2(p.x * 0.34 + TIME * 0.004, p.y * 1.15 + 0.1)); c = mix(c, mix(up * 0.80, mix(up, lowc, 0.75) * 1.05, smoothstep(0.32, 0.66, b)), cover * 0.75 * smoothstep(0.02, 0.30, p.y)); }
	float h1 = (ridge(p.x, 1.1) - 0.22) * 0.30 * hills, h2 = (ridge(p.x * 1.3, 4.0) - 0.30) * 0.17 * hills;
	c = mix(c, mix(mix(lowc, hill_a, 0.35), hill_a, smoothstep(-0.02, max(h1, 0.05), p.y)), smoothstep(0.0025, -0.0025, p.y - h1));
	c = mix(c, mix(mix(lowc, hill_b, 0.40), hill_b, smoothstep(-0.02, max(h2, 0.04), p.y)), smoothstep(0.0025, -0.0025, p.y - h2));
	if (bow > 0.0) {   // it comes down behind the far trees, in front of the hills
		float x = (length(p - vec2(0.66, -0.25)) - 0.585) / 0.066;
		vec3 b = clamp(vec3(1.0 - abs(x - 0.90) * 2.5, 1.0 - abs(x - 0.52) * 2.3, 1.0 - abs(x - 0.14) * 2.5), 0.0, 1.0);
		b.r += clamp(1.0 - abs(x - 0.04) * 6.0, 0.0, 1.0) * 0.35;
		c += b * bow * 0.40 * smoothstep(-0.02, 0.05, p.y);
	}
	// a far line of trees, round heads of two sizes, softened by the air
	if (trees > 0.0) {
		float x1 = p.x * 19.0, x2 = p.x * 33.0 + 0.4; float i1 = floor(x1), i2 = floor(x2);
		float r1 = fract(sin(i1 * 12.99) * 43758.5), r2 = fract(sin(i2 * 78.23) * 43758.5);
		float c1 = sqrt(max(0.0, 1.0 - pow((fract(x1) - 0.5) * 1.75, 2.0))) * (0.022 + 0.022 * r1), c2 = sqrt(max(0.0, 1.0 - pow((fract(x2) - 0.5) * 1.8, 2.0))) * (0.016 + 0.014 * r2);
		float t1 = c1 + 0.004 * texture(nz, p * 3.0).r, t2 = c2 + 0.004 * texture(nz, p * 4.0 + 0.3).r;
		vec3 wl = mix(wood, lowc, 0.12);
		c = mix(c, mix(mix(farc, wl, 0.45), wl * 1.06, smoothstep(0.0, 0.045, p.y)), smoothstep(0.003, -0.002, p.y - t1));
		c = mix(c, mix(farc, wood * (0.80 + 0.14 * r2 + 0.16 * texture(nz, p * vec2(5.0, 7.0)).r), smoothstep(-0.004, 0.024, p.y)), smoothstep(0.003, -0.002, p.y - t2));
	}
	// level country running to the foot of the hills: fields in bands, or open water
	float dn = max(0.0, -p.y); vec2 fq = vec2(p.x / (dn + 0.05), 1.0 / (dn + 0.05));
	float bands = texture(nz, vec2(fq.x * 0.05, fq.y * 0.11), 3.0).r * 0.6 + texture(nz, vec2(fq.x * 0.16 + 0.4, fq.y * 0.33), 3.0).g * 0.4;
	float hedge = smoothstep(0.62, 0.68, texture(nz, vec2(p.x * 0.9 + floor(fq.y * 1.4) * 0.37, 0.13)).r + 0.16) * smoothstep(0.55, 0.95, fract(fq.y * 1.4));
	vec3 land = mix(farc * 0.86, mix(farc * 1.12, lowc, 0.10), smoothstep(0.36, 0.62, bands)); land = mix(land, wood * 0.88, hedge * 0.3);
	vec3 seac = farc + (lowc - farc) * smoothstep(0.56, 0.66, texture(nz, vec2(p.x * 0.5 + TIME * 0.002, p.y * 9.0)).r) * 0.45;
	c = mix(c, mix(mix(land, seac, 1.0 - trees), farc, smoothstep(0.10, 0.16, dn) + (1.0 - smoothstep(0.0, 0.02, dn)) * 0.4), smoothstep(0.003, 0.0, p.y));
	ALBEDO = c * dim;
}
