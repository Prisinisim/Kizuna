shader_type canvas_item;
render_mode unshaded, blend_disabled;
// the last touch on the 3D picture, as a photographer would: a soft glow round bright things, the far and near
// edges a little out of focus like a photo of a small model, warm lights over cool shade, and quiet corners
uniform sampler2D near_t : filter_linear, repeat_disable;   // a quarter of the size
uniform sampler2D wide_t : filter_linear, repeat_disable;   // small and spread wide
uniform vec3 cool = vec3(0.96, 1.0, 1.05);
uniform vec3 warm = vec3(1.035, 1.0, 0.95);
uniform float glow = 0.5;
uniform float punch = 0.22;
uniform float rich = 1.22;
uniform vec2 focus = vec2(0.20, 0.16);   // how much of the top and of the bottom goes soft
uniform float corner = 0.13;
uniform float rays = 0.0;
uniform vec2 drift = vec2(0.0);
// The 3D picture is often drawn smaller than the window and stretched. Plain stretching smears it, so each dot is
// weighed from the sixteen round it (Catmull-Rom, in five looks), which keeps edges crisp
vec3 crisp(sampler2D t, vec2 u, vec2 px) {
	vec2 p = u / px, m = floor(p - 0.5) + 0.5, f = p - m;
	vec2 w0 = f * (-0.5 + f * (1.0 - 0.5 * f)), w1 = 1.0 + f * f * (-2.5 + 1.5 * f), w2 = f * (0.5 + f * (2.0 - 1.5 * f)), w3 = f * f * (-0.5 + 0.5 * f);
	vec2 w12 = w1 + w2, a = (m - 1.0) * px, b = (m + w2 / w12) * px, d = (m + 2.0) * px;
	vec3 mid = texture(t, b).rgb; float s = w12.x * w0.y + w0.x * w12.y + w12.x * w12.y + w3.x * w12.y + w12.x * w3.y;
	vec3 up = texture(t, vec2(b.x, a.y)).rgb, lf = texture(t, vec2(a.x, b.y)).rgb, rt = texture(t, vec2(d.x, b.y)).rgb, dn = texture(t, vec2(b.x, d.y)).rgb;
	vec3 c = (up * w12.x * w0.y + lf * w0.x * w12.y + mid * w12.x * w12.y + rt * w3.x * w12.y + dn * w12.x * w3.y) / s;
	return clamp(c, min(mid, min(min(up, dn), min(lf, rt))), max(mid, max(max(up, dn), max(lf, rt))));   // no bright or dark rings
}
void fragment() {
	vec2 u = UV; vec3 c = crisp(TEXTURE, u, TEXTURE_PIXEL_SIZE), n = texture(near_t, u).rgb, w = texture(wide_t, u).rgb;
	float soft = max(smoothstep(focus.x, 0.0, u.y), smoothstep(1.0 - focus.y, 1.0, u.y)); c = mix(c, mix(n, w, soft * 0.25), soft * 0.62);
	// light spills over from bright places
	vec3 b = max(w - 0.58, vec3(0.0)); b += max(n - 0.80, vec3(0.0)) * 0.6; c = 1.0 - (1.0 - c) * (1.0 - clamp(b * glow, 0.0, 0.6));
	// local contrast: what stands out from its surroundings stands out a little more
	c += (c - w) * 0.10 + (c - n) * 0.26 * (1.0 - soft);
	// slanting light through the leaves
	if (rays > 0.0) {
		float a = (u.x * 1.0 + u.y * 0.62) * 9.0 + drift.x; float s = sin(a + sin(a * 0.43 + TIME * 0.05) * 1.7) * 0.5 + sin(a * 2.3 + TIME * 0.09) * 0.3;
		c += warm * smoothstep(0.15, 0.9, s) * rays * smoothstep(1.05, 0.0, u.y + u.x * 0.45);
	}
	float l = dot(c, vec3(0.30, 0.59, 0.11)); float st = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b)); c = mix(vec3(l), c, mix(rich, min(rich, 1.0), smoothstep(0.40, 0.80, st)));
	c = mix(c, c * c * (3.0 - 2.0 * c), punch); c *= mix(cool, warm, smoothstep(0.10, 0.75, l));
	vec2 q = u - 0.5; c *= 1.0 - corner * smoothstep(0.18, 0.62, dot(q, q) * 1.25);
	COLOR = vec4(c, 1.0);
}
