shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/lit.gdshaderinc"
// low mist lying in sheets over the land; it thins out round your feet
uniform sampler2D nz : filter_linear_mipmap, repeat_enable;
uniform float open_r = 2.2;
varying vec3 wp;
varying float lay;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lay = wp.y; }
void fragment() {
	float t = TIME * 0.012; vec2 p = wp.xz * vec2(0.055, 0.085) + vec2(lay * 1.7, lay * 0.9);
	float n = texture(nz, p + vec2(t, t * 0.3)).r * 0.62 + texture(nz, p * 2.6 - vec2(t * 1.9, -t)).r * 0.38;
	float al = smoothstep(0.40, 0.70, n + 0.06) * mix(0.34, 0.15, clamp(lay * 0.7, 0.0, 1.0));
	vec2 d = (wp.xz - see.xz) * vec2(1.0, 1.15); al *= mix(0.03, 1.0, smoothstep(open_r * 0.55, open_r * 2.1, length(d)));
	vec3 c = fog_col.rgb * (0.94 + 0.22 * n) + sun_col * 0.05 + lantern(wp, vec3(0.0, 1.0, 0.0), 1.0) * 0.22 + textureLod(lmap, (wp.xz - lmap_rect.xy) * lmap_rect.zw, 0.0).a * lamp_col.rgb * 0.16;
	ALBEDO = l2s(clamp(tone(c), 0.0, 1.0)); ALPHA = clamp(al * wet.z, 0.0, 0.8);
}
