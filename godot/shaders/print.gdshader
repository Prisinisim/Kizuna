shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// a footprint pressed in the ground, with a little coloured dust left in it
uniform sampler2D prints : filter_linear, repeat_disable;
uniform vec4 dust : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform float home = 0.0;      // 1 when whoever left them is out and about
global uniform vec3 sun_col;
global uniform vec4 lamp_col;
varying flat vec4 inst;        // x cell, y shown, z phase, w how fresh
void vertex() { inst = INSTANCE_CUSTOM; }
void fragment() {
	vec2 u = (UV * 0.94 + 0.03 + vec2(mod(inst.x, 4.0), floor(inst.x / 4.0))) * vec2(0.25, 0.5);
	vec3 t = textureLod(prints, u, 0.0).rgb;
	float beat = 0.5 + 0.5 * sin(TIME * 2.2 - inst.z * 0.55);
	float day = clamp(dot(sun_col, vec3(0.33)), 0.25, 1.0);
	float dark = home * smoothstep(0.75, 0.40, day);   // at night the dust itself shines
	float glow = pow(t.g, mix(1.0, 0.55, dark)) * mix(0.55, 0.85 + 0.35 * beat, home);
	vec3 c = mix(vec3(0.30, 0.20, 0.13) * day, vec3(0.93, 0.88, 0.70) * day, clamp(t.b * 1.2 - t.r, 0.0, 1.0));
	float a = max(t.r * 0.60, t.b * 0.20);
	c = mix(c, dust.rgb * mix(1.0, 1.7 + 0.5 * dark, home), clamp(glow, 0.0, 1.0));
	a = max(a, clamp(glow, 0.0, 1.0) * 0.95);
	float pop = inst.y;
	ALBEDO = c; ALPHA = a * pop * mix(0.72, 1.0, inst.w);
}
