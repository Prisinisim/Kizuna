shader_type canvas_item;
render_mode unshaded, blend_disabled;
// a smaller, softer copy of the picture: step 1 shrinks it, step 2 spreads it wide
uniform float step2 = 0.0;
uniform vec2 px = vec2(0.002);   // one dot of the picture it reads
void fragment() {
	vec2 u = UV; vec3 c;
	if (step2 < 0.5) {
		c = (texture(TEXTURE, u + px * vec2(-1.0, -1.0)).rgb + texture(TEXTURE, u + px * vec2(1.0, -1.0)).rgb + texture(TEXTURE, u + px * vec2(-1.0, 1.0)).rgb + texture(TEXTURE, u + px * vec2(1.0, 1.0)).rgb) * 0.25;
	} else {
		c = texture(TEXTURE, u).rgb * 0.12; float w = 0.12;
		for (int i = 0; i < 16; i++) { float a = float(i) * 2.39996, r = sqrt(float(i) + 0.7) * 1.75, k = exp(-r * r * 0.028) * 0.11; c += texture(TEXTURE, u + vec2(cos(a), sin(a)) * r * px).rgb * k; w += k; }
		c /= w;
	}
	COLOR = vec4(c, 1.0);
}
