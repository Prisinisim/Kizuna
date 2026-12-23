shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/lit.gdshaderinc"
// blades, flowers and petals: coloured per point, bent by the wind and pushed aside by feet
global uniform vec4 feet;
varying vec3 col;
void vertex() {
	vec4 mt = unpack(CUSTOM0.x); vec3 a = s2l(COLOR.rgb); if (mt.z == 9.0) a *= INSTANCE_CUSTOM.rgb;
	if (shot.x > 0.0) VERTEX *= 1.0 - smoothstep(shot.y - 0.4, shot.y, dot(MODEL_MATRIX[3].xyz - see.xyz, to_cam));
	if (shot.x > 0.0) VERTEX.y /= 1.0 + max(VERTEX.y, 0.0) * 4.0 * (1.0 - stays(MODEL_MATRIX));   // long grass bows down before a lens
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 N = normalize(mat3(MODEL_MATRIX) * NORMAL);
	float g = sin(TIME * 1.1 - wp.x * 0.55 + wp.z * 0.35), t = TIME * 2.4 + wp.x * 2.1 + wp.z * 1.7;
	vec3 o = vec3(0.09 + 0.10 * g + 0.05 * sin(t), -0.02, 0.04 * sin(t * 0.8)) * mt.w;
	vec2 d = wp.xz - feet.xz; float l = length(d); o.xz += d / max(l, 0.05) * mt.w * 0.30 * smoothstep(0.62, 0.12, l); o.y -= mt.w * 0.12 * smoothstep(0.5, 0.1, l);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(o, 0.0)).xyz;
	vec4 lm = ground_light(wp); float dm = clamp((dot(N, sun_dir) + 0.3) / 1.3, 0.0, 1.0), tip = clamp(mt.w * 1.1, 0.0, 1.0), sky = 1.0;
	if (slope.z > 0.5) { lm.a = mix(1.0, sun_on(wp, 0.16), lamp_col.a); sky = shade_map(wp.xz).g; }
	float ao = sky * mix(0.55, 1.0, tip);
	float shine = 0.0; if (wet.x > 0.0) soak(a, shine, 0.75);
	vec3 c = a * (soft_light(N) * ao * (0.62 + 0.38 * lm.a) + sun_col * dm * lm.a * mix(0.62, 1.06 + 0.20 * g, tip) + lm.rgb + lantern(wp, vec3(0.0, 1.0, 0.0), 0.6) * ao);
	c += a * vec3(1.10, 1.12, 0.50) * sun_col * lm.a * tip * tip * 0.42;   // sun through the tips
	c += sky_col * shine * tip * tip * 0.10;
	col = finish(c, length(CAMERA_POSITION_WORLD - wp));
}
void fragment() { ALBEDO = col; }
