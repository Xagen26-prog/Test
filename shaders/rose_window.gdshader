shader_type canvas_item;
render_mode unshaded;

uniform float anim_time = 0.0;
uniform float seed = 1.0;
uniform int petals = 12;
uniform float glow_speed = 0.8;
uniform float glow_strength = 1.0;
uniform vec4 glass_color_a : source_color = vec4(0.478, 0.149, 0.800, 1.0);
uniform vec4 glass_color_b : source_color = vec4(0.608, 0.188, 1.000, 1.0);
uniform vec4 glass_color_c : source_color = vec4(0.776, 0.420, 1.000, 1.0);
uniform vec4 frame_color : source_color = vec4(0.180, 0.086, 0.322, 1.0);
uniform vec4 frame_highlight : source_color = vec4(0.420, 0.227, 0.690, 1.0);
uniform vec4 halo_color : source_color = vec4(0.608, 0.188, 1.000, 1.0);
uniform float glass_radius = 0.695;
uniform float outer_radius = 0.905;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm2(vec2 p) {
	return 0.58 * value_noise(p) + 0.42 * value_noise(p * 2.07 + vec2(9.1, 3.7));
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float t = anim_time * glow_speed;

	// Soft violet halo outside the stone ring.
	float edge_fade = 1.0 - smoothstep(0.84, 1.0, r);
	float halo = exp(-max(r - outer_radius, 0.0) * 5.2) * 0.50;
	halo *= glow_strength * (0.88 + 0.12 * sin(t * 1.8)) * edge_fade;
	vec3 halo_col = mix(halo_color.rgb, glass_color_c.rgb, 0.28);
	vec3 col = halo_col * (0.88 + 0.10 * sin(t * 1.3 + 0.6));
	float alpha = clamp(halo, 0.0, 1.0);

	// Polar petal cell.
	float pf = float(max(petals, 1));
	float sector = TAU / pf;
	float fa = ang / sector;
	float cell = floor(fa + 0.5);
	float da = (fa - cell) * sector;
	float petal_id = mod(cell + pf, pf);
	float alt = mod(petal_id, 2.0);
	float phash = hash11(petal_id * 3.17 + seed * 5.31);
	float b_dist = abs(fract(fa) - 0.5); // 0 on a spoke between petals

	// Petal ellipse in rotated local space (radial x, tangential y).
	const float RC = 0.405;
	const float PR = 0.252;
	const float PW = 0.116;
	vec2 pd = vec2(r * cos(da) - RC, r * sin(da));
	float e = length(vec2(pd.x / PR, pd.y / PW));

	float lighting = 0.5 - 0.5 * p.y / max(r, 0.0001); // 1 at top, 0 at bottom
	float stone_noise = fbm2(vec2(ang * 2.6, r * 9.0) + vec2(seed * 2.1, seed * 0.7));
	float radial_light = clamp(0.18 + 0.56 * lighting + 0.24 * stone_noise, 0.0, 1.0);

	// --- Glass disk ---------------------------------------------------------
	float web_tex = 0.5 + 0.5 * sin(r * 34.0 + ang * 4.0 + stone_noise * 5.0);
	vec3 web = mix(frame_color.rgb * 0.60, frame_highlight.rgb * 0.62, 0.22 + 0.34 * lighting + 0.16 * web_tex);
	web *= 0.90 + 0.14 * web_tex;
	// Subtle highlight on the spokes so the tracery reads as carved stone.
	float spoke_glint = (1.0 - smoothstep(0.0, 0.050, b_dist)) * smoothstep(0.14, 0.26, r);
	web += frame_highlight.rgb * spoke_glint * 0.24;

	vec3 glass = web;

	// Small round jewels sitting on the spokes between the petals.
	float stud_d = length(vec2(r - 0.545, (fract(fa) - 0.5) * sector * 0.545));
	float stud_rim = smoothstep(0.040, 0.045, stud_d) * (1.0 - smoothstep(0.053, 0.062, stud_d));
	glass = mix(glass, frame_color.rgb * 0.44, stud_rim * 0.82);
	float stud_mask = 1.0 - smoothstep(0.030, 0.038, stud_d);
	vec3 stud_col = mix(glass_color_b.rgb, glass_color_c.rgb, 0.35 + 0.35 * phash);
	stud_col = mix(stud_col, vec3(1.0, 0.90, 1.0), 0.22 + 0.20 * alt);
	stud_col *= 0.84 + 0.20 * sin(t * 1.25 + petal_id * sector);
	glass = mix(glass, stud_col, stud_mask);

	// Central medallion.
	float pulse = 0.90 + 0.10 * sin(t * 1.55 + 0.4);
	float star = pow(abs(cos(ang * pf * 0.5)), 5.0);
	vec3 medallion = mix(glass_color_b.rgb, glass_color_c.rgb, 0.40 + 0.25 * star);
	medallion = mix(medallion, vec3(1.0, 0.86, 1.0), clamp(0.10 + 0.44 * star, 0.0, 1.0));
	medallion += glass_color_c.rgb * 0.30 * (1.0 - smoothstep(0.0, 0.07, r));
	medallion *= pulse * (0.95 + 0.24 * glow_strength);
	float medallion_mask = 1.0 - smoothstep(0.074, 0.084, r);
	glass = mix(glass, medallion, medallion_mask);

	// Bevel ring around the central medallion.
	float med_ring = smoothstep(0.088, 0.096, r) * (1.0 - smoothstep(0.112, 0.124, r));
	vec3 med_ring_col = mix(frame_highlight.rgb, glass_color_c.rgb, 0.38 + 0.24 * lighting);
	med_ring_col *= 0.88 + 0.18 * sin(t * 1.4 + 0.8);
	glass = mix(glass, med_ring_col, med_ring * 0.92);
	float med_rim = smoothstep(0.136, 0.148, r) * (1.0 - smoothstep(0.162, 0.176, r));
	glass = mix(glass, web * 0.68, med_rim * 0.72);

	// Petal stained glass.
	vec3 petal_col = mix(glass_color_a.rgb, glass_color_b.rgb, 0.22 + 0.78 * phash);
	petal_col = mix(petal_col, glass_color_c.rgb, smoothstep(0.42, 0.98, e) * (0.20 + 0.34 * alt) + 0.06 * alt);
	// Glassy ripple bands.
	float ripple = 0.5 + 0.5 * sin(pd.x * 36.0 + pd.y * 22.0 + phash * TAU);
	petal_col *= 0.88 + 0.20 * ripple;

	// Bright outer tip jewel.
	float tip = 1.0 - smoothstep(0.036, 0.058, length(vec2(pd.x - 0.196, pd.y)));
	petal_col = mix(petal_col, mix(glass_color_c.rgb, vec3(1.0, 0.90, 1.0), 0.12), tip * 0.64);

	// Inner almond jewel.
	float jewel = length(vec2((pd.x + 0.018) / 0.150, pd.y / 0.048));
	float jewel_mask = (1.0 - smoothstep(0.72, 0.98, jewel)) * smoothstep(0.0, 0.45, e);
	vec3 jewel_col = mix(glass_color_b.rgb, glass_color_c.rgb, 0.52 + 0.26 * alt);
	jewel_col = mix(jewel_col, vec3(1.0, 0.92, 1.0), 0.10 + 0.16 * lighting);
	petal_col = mix(petal_col, jewel_col, jewel_mask * 0.88);

	// Lead line around the inner jewel.
	float jewel_lead = smoothstep(0.95, 1.04, jewel) * (1.0 - smoothstep(1.12, 1.25, jewel));
	petal_col = mix(petal_col, frame_color.rgb * 0.50, jewel_lead * 0.72);

	// Each petal breathes with its own phase.
	float petal_pulse = 0.86 + 0.14 * sin(t * (0.85 + phash * 0.55) + phash * TAU + pd.x * 2.2);
	petal_col *= 0.86 + 0.22 * (1.0 - smoothstep(0.0, 0.95, e));
	petal_col *= petal_pulse;

	// A slow highlight travels around the rosette.
	float glint = pow(0.5 + 0.5 * sin(t * 0.85 - petal_id * sector - pd.x * 4.2), 7.0);
	petal_col += vec3(1.0, 0.72, 1.0) * glint * 0.42 * glow_strength;
	petal_col *= 0.96 + 0.18 * glow_strength;

	float opening = 1.0 - smoothstep(0.80, 0.86, e);
	opening *= smoothstep(0.158, 0.176, r);
	glass = mix(glass, petal_col, opening);

	// Dark leading around the opening.
	float petal_ring = smoothstep(0.85, 0.91, e) * (1.0 - smoothstep(0.95, 1.01, e));
	glass = mix(glass, frame_color.rgb * 0.42, petal_ring * 0.50);

	// Soft overall pulse on the glass so the whole window breathes together.
	glass *= 0.94 + 0.06 * sin(t * 1.1 + 1.2);

	// --- Outer stone frame --------------------------------------------------
	float frame_mask = 1.0 - smoothstep(outer_radius - 0.006, outer_radius + 0.006, r);
	float glass_mask = 1.0 - smoothstep(glass_radius - 0.005, glass_radius + 0.005, r);

	vec3 frame_col = mix(frame_color.rgb * 0.56, frame_highlight.rgb * 0.82, 0.18 + 0.50 * lighting);
	// Recessed groove just inside the stone band.
	float groove = smoothstep(glass_radius + 0.036, glass_radius + 0.052, r) * (1.0 - smoothstep(glass_radius + 0.064, glass_radius + 0.078, r));
	frame_col = mix(frame_col, vec3(0.040, 0.020, 0.075), groove * 0.75);

	// Main ring of radial stones with dark joints.
	float stone_band = smoothstep(glass_radius + 0.064, glass_radius + 0.078, r) * (1.0 - smoothstep(outer_radius - 0.038, outer_radius - 0.024, r));
	float joint_width = 0.026 + 0.016 * smoothstep(0.80, 0.90, r);
	float joint = 1.0 - smoothstep(joint_width * 0.55, joint_width, b_dist);
	vec3 ring_stone = mix(frame_color.rgb * 0.80, frame_highlight.rgb, radial_light);
	ring_stone = mix(ring_stone, glass_color_c.rgb * 0.72, 0.14 + 0.24 * lighting);
	ring_stone *= 0.84 + 0.28 * fbm2(vec2(pd.x * 8.0 + petal_id * 1.9, pd.y * 13.0 + seed));
	// Light catches the upper side of each stone segment.
	float seg_light = smoothstep(0.26, 0.84, radial_light) * (1.0 - joint * 0.7);
	ring_stone += frame_highlight.rgb * seg_light * 0.22;
	ring_stone = mix(ring_stone, frame_color.rgb * 0.30, joint * 0.78);
	frame_col = mix(frame_col, ring_stone, stone_band);

	// Inner bevel: a bright lip directly around the glass.
	float inner_lip = smoothstep(glass_radius, glass_radius + 0.008, r) * (1.0 - smoothstep(glass_radius + 0.020, glass_radius + 0.032, r));
	vec3 lip_col = mix(frame_highlight.rgb, glass_color_c.rgb, 0.30 + 0.34 * lighting);
	lip_col += vec3(0.08, 0.05, 0.10) * lighting;
	frame_col = mix(frame_col, lip_col, inner_lip * 0.94);

	// Outer bevel and a dark edge.
	float outer_lip = smoothstep(outer_radius - 0.034, outer_radius - 0.022, r) * (1.0 - smoothstep(outer_radius - 0.012, outer_radius - 0.004, r));
	vec3 outer_col = mix(frame_highlight.rgb, glass_color_c.rgb, 0.30 + 0.30 * lighting);
	frame_col = mix(frame_col, outer_col, outer_lip * (0.50 + 0.40 * lighting));
	float outer_edge = smoothstep(outer_radius - 0.012, outer_radius - 0.003, r);
	frame_col = mix(frame_col, frame_color.rgb * 0.30, outer_edge * 0.88);

	// Composite halo -> frame -> glass.
	col = mix(col, frame_col, frame_mask);
	alpha = mix(alpha, 1.0, frame_mask);
	col = mix(col, glass, glass_mask);
	alpha = mix(alpha, 1.0, glass_mask);

	if (alpha < 0.004) {
		discard;
	}
	COLOR = vec4(max(col, vec3(0.0)), clamp(alpha, 0.0, 1.0));
}
