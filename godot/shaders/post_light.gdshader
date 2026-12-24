shader_type canvas_item;
render_mode unshaded, blend_disabled;
// the color half of post.gdshader, for the Smooth picture: the same warm lights, cool shade and quiet corners
// with a single look at the picture and none of its blurs
uniform vec3 cool = vec3(0.96, 1.0, 1.05);
uniform vec3 warm = vec3(1.035, 1.0, 0.95);
uniform float punch = 0.22;
uniform float rich = 1.22;
uniform float corner = 0.13;
void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	float l = dot(c, vec3(0.30, 0.59, 0.11)); float st = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b)); c = mix(vec3(l), c, mix(rich, min(rich, 1.0), smoothstep(0.40, 0.80, st)));
	c = mix(c, c * c * (3.0 - 2.0 * c), punch); c *= mix(cool, warm, smoothstep(0.10, 0.75, l));
	vec2 q = UV - 0.5; c *= 1.0 - corner * smoothstep(0.18, 0.62, dot(q, q) * 1.25);
	COLOR = vec4(c, 1.0);
}
