shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;
// little lights and scraps in the air. COLOR is the tint; CUSTOM0 = shape, how much it glows, turn, stretch
varying flat vec4 cu;
varying vec4 vc;
void vertex() {
	cu = CUSTOM0; vc = COLOR;   // VERTEX is the middle, UV the corner, UV2.x the size
	float a = cu.b, ca = cos(a), sa = sin(a);
	vec2 q = vec2(UV.x - 0.5, 0.5 - UV.y) * vec2(1.0, cu.a); q = vec2(q.x * ca - q.y * sa, q.x * sa + q.y * ca) * UV2.x;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	if (cu.r > 7.5 && cu.r < 9.5) {   // blade arcs and rings of light are never cut off by the ground they pass through
		vec4 n = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p, 1.0) + vec4(0.0, 0.0, min(UV2.x * 0.7, 2.2), 0.0));
		POSITION.z = n.z / n.w * POSITION.w;
	}
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float r = length(p), al = 0.0; vec3 c = vc.rgb; int k = int(cu.r + 0.5);
	if (k == 0) { al = pow(max(1.0 - r, 0.0), 2.0); c = mix(c, vec3(1.0), pow(max(1.0 - r * 1.7, 0.0), 2.0)); }
	else if (k == 1) {   // flame: a drop with a cream heart
		vec2 q = p; q.y = -q.y; float y = q.y * 0.5 + 0.5; float w = 0.62 * sqrt(max(y * 1.25, 0.0)) * pow(max(1.0 - y, 0.0), 0.75) * 1.9;
		q.x += sin(y * 5.0 + TIME * 9.0) * 0.06 * y; float d = abs(q.x) / max(w, 0.001); if (y <= 0.0 || y >= 1.0) d = 9.0;
		al = smoothstep(1.0, 0.86, d); float core = smoothstep(0.80, 0.25, d) * smoothstep(0.78, 0.30, y); c = mix(c, vec3(1.0, 0.95, 0.80), core * 0.95);
		float hl = pow(max(1.0 - r, 0.0), 1.6) * 0.35; al = max(al, hl);
	}
	else if (k == 2) {   // water drop
		float d = r * 1.15; al = smoothstep(1.0, 0.88, d); c = mix(c * 0.85, c + 0.25, smoothstep(0.9, 0.1, length(p + vec2(0.25, 0.3)))); c += smoothstep(0.24, 0.10, length(p + vec2(0.32, 0.38)));
	}
	else if (k == 3) {   // petal or leaf
		vec2 q = p; float w = 0.50 * (1.0 - q.y * q.y); al = smoothstep(1.0, 0.85, abs(q.x) / max(w, 0.001)) * step(abs(q.y), 1.0); c *= 0.86 + 0.24 * smoothstep(0.0, 0.1, q.x);
	}
	else if (k == 4) {   // stone
		float an = atan(p.y, p.x), e = 0.80 + 0.09 * sin(an * 3.0 + cu.b * 5.0) + 0.06 * sin(an * 5.0 + 1.0); al = smoothstep(e, e - 0.08, r); c *= 0.62 + 0.55 * clamp(0.5 - p.y * 0.6 - p.x * 0.35, 0.0, 1.0);
	}
	else if (k == 5) {   // four-point star
		vec2 q = abs(p); float d = pow(q.x, 0.55) + pow(q.y, 0.55); al = smoothstep(1.0, 0.72, d) + pow(max(1.0 - r, 0.0), 3.0) * 0.6; c = mix(c, vec3(1.0), smoothstep(0.8, 0.3, d)); al = min(al, 1.0);
	}
	else if (k == 6) {   // swirl of wind
		float an = atan(p.y, p.x) / 6.2831853 + 0.5; float w = 0.13 * smoothstep(0.0, 0.8, an); al = smoothstep(w, w * 0.35, abs(r - 0.72)) * smoothstep(0.03, 0.5, an);
	}
	else if (k == 7) { al = smoothstep(1.0, 0.25, r + 0.12 * sin(p.x * 7.0 + cu.b * 3.0) * sin(p.y * 6.0)) * 0.85; c *= 0.9 + 0.14 * -p.y; }
	else if (k == 8) {   // the arc of a blade
		vec2 q = p + vec2(0.0, 0.62); float rr = length(q), an = atan(q.x, q.y); float w = 0.26 * pow(max(1.0 - abs(an) / 1.05, 0.0), 0.8);
		float d = (rr - 1.05) / max(w, 0.001); al = smoothstep(1.0, 0.6, abs(d)) * step(abs(an), 1.05); c = mix(c, vec3(1.0), smoothstep(0.9, 0.0, abs(d - 0.2)));
	}
	else if (k == 10) { vec2 q = vec2(p.x, -p.y) * 1.25; float yy = q.y + 0.15 - 0.75 * sqrt(abs(q.x)) * 0.8; float d = q.x * q.x * 1.25 + yy * yy; al = smoothstep(0.80, 0.68, d); c = mix(c, vec3(1.0), smoothstep(0.35, 0.0, length(q - vec2(-0.4, 0.4)))); }
	else { float w = 0.10; al = smoothstep(w, 0.0, abs(r - 0.86)); }
	al *= vc.a;
	if (al < 0.004) discard;
	ALBEDO = c * al; ALPHA = al * (1.0 - cu.g);
}
