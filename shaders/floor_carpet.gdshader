shader_type canvas_item;
render_mode unshaded;

uniform float anim_time = 0.0;

uniform float seed = 4.0;
uniform float tile_scale = 3.6;
uniform float perspective = 0.70;
uniform float horizon = 0.45;
uniform vec4 floor_dark : source_color = vec4(0.090, 0.043, 0.161, 1.0);
uniform vec4 floor_light : source_color = vec4(0.133, 0.063, 0.239, 1.0);
uniform vec4 grout_color : source_color = vec4(0.050, 0.024, 0.090, 1.0);
uniform vec4 carpet_color : source_color = vec4(0.369, 0.141, 0.561, 1.0);
uniform vec4 carpet_accent : source_color = vec4(0.753, 0.361, 0.659, 1.0);
uniform vec4 carpet_shadow : source_color = vec4(0.196, 0.067, 0.337, 1.0);
uniform float carpet_half_top = 0.105;
uniform float carpet_half_bottom = 0.190;
uniform vec2 light_pos = vec2(0.3828, -2.45);
uniform float light_intensity = 1.0;
uniform vec4 light_color : source_color = vec4(0.608, 0.188, 1.000, 1.0);
uniform float flicker_speed = 6.5;
uniform float flicker_amount = 0.12;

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
	return 0.58 * value_noise(p) + 0.42 * value_noise(p * 2.07 + vec2(7.3, 12.9));
}

void fragment() {
	const float ASPECT = 1.7777778;
	vec2 uv = UV;
	float y = clamp(uv.y, 0.0, 1.0);

	// Flicker is shared with the wall so the light pool breathes as one lamp.
	float flicker = 1.0 + flicker_amount * (
		sin(anim_time * flicker_speed) * 0.55 +
		sin(anim_time * flicker_speed * 2.17 + 1.3) * 0.30 +
		sin(anim_time * flicker_speed * 0.41 + 0.7) * 0.25
	);

	// --- Perspective flagstones --------------------------------------------
	float depth = 1.0 / (y * perspective + horizon);
	float fz = depth * tile_scale;
	float row = floor(fz);
	float fx = (uv.x - 0.5) * ASPECT * depth * 2.1;
	fx += (hash21(vec2(row + 1.7, seed * 2.31)) - 0.5) * 0.55 + mod(row, 2.0) * 0.32;

	vec2 id = vec2(floor(fx), row);
	vec2 f = vec2(fract(fx), fract(fz));
	float rnd = hash21(id + seed * vec2(3.7, 1.3));
	float rnd2 = hash21(id * 1.61 + seed * vec2(5.1, 2.9));

	// Joint masks. Widths are tuned per screen row so joints stay thin near the wall.
	float edge_x = min(f.x, 1.0 - f.x) / 0.0105;
	float wz = mix(0.090, 0.022, smoothstep(0.0, 0.55, y));
	float edge_z = min(f.y, 1.0 - f.y) / wz;
	float edge = min(edge_x, edge_z);
	float joint = 1.0 - smoothstep(0.80, 1.30, edge);

	float top_bevel = 1.0 - smoothstep(0.0, 0.13, f.y);
	float bottom_bevel = smoothstep(0.84, 1.0, f.y);
	float slab_noise = fbm2(vec2(f.x * 2.6, f.y * 1.8) + id * 2.9 + seed);
	vec3 slab = mix(floor_dark.rgb, floor_light.rgb, 0.18 + 0.64 * rnd + 0.20 * slab_noise);
	slab += vec3(0.070, 0.045, 0.110) * top_bevel * (0.25 + 0.55 * rnd2);
	slab *= 1.0 - 0.32 * bottom_bevel;
	slab *= 0.88 + 0.24 * slab_noise;
	// Hairline crack on a few slabs.
	float crack_src = fbm2(vec2(f.x * 2.2, f.y * 2.8) + id * 4.3 + 9.7 + seed);
	float crack = (1.0 - smoothstep(0.0, 0.018, abs(crack_src - 0.5))) * step(0.62, rnd2) * smoothstep(0.05, 0.18, edge);
	slab = mix(slab, grout_color.rgb, crack * 0.62);
	slab = mix(slab, grout_color.rgb, joint * 0.94);

	// Contact shadow under the wall.
	slab *= mix(0.30, 1.0, smoothstep(0.0, 0.15, y));

	// Purple bounce light from the sconce, stretched across the floor plane.
	vec2 lp = (uv - light_pos) * vec2(ASPECT * 0.92, 0.72);
	float ld = length(lp);
	float pool = exp(-ld * ld * 0.30);
	float near_pool = 1.0 / (1.0 + ld * ld * 2.3);
	float light_amt = (0.42 * pool + 0.58 * near_pool) * flicker * light_intensity;
	float glint = 0.35 + 0.40 * top_bevel * (0.35 + 0.65 * rnd2) + 0.25 * (1.0 - joint);
	slab += light_color.rgb * light_amt * glint * (0.20 + 0.24 * slab_noise);
	// Weak cool fill keeps the far corners from going completely black.
	slab += vec3(0.06, 0.025, 0.11) * (0.4 + 0.6 * slab_noise) * (1.0 - smoothstep(0.0, 0.8, y) * 0.4);

	// --- Carpet runner ------------------------------------------------------
	float carpet_t = smoothstep(0.0, 0.94, y);
	float hw = mix(carpet_half_top, carpet_half_bottom, carpet_t);
	hw *= 1.0 + 0.014 * sin(y * 9.0 + 0.7);
	float cx = (uv.x - 0.5) / hw;
	float acx = abs(cx);
	float inside = 1.0 - smoothstep(1.0 - 0.006, 1.0 + 0.006, acx);
	// Soft shadow where the runner meets the flagstones.
	float outside_shadow = (1.0 - smoothstep(1.0, 1.055, acx)) * (1.0 - inside);
	vec3 col = mix(slab, slab * 0.42, outside_shadow * 0.72);

	float band = 1.0 - acx; // 0 at the runner edge, 1 at its centre line

	// Woven field: broad longitudinal folds plus a faint cross-weave.
	float field_fold = 0.5 + 0.5 * sin(cx * 2.8 + sin(y * 11.0) * 0.35 + 0.6);
	float cross_weave = 0.5 + 0.5 * sin(y * 190.0 + cx * 6.0);
	vec3 carp = mix(carpet_shadow.rgb, carpet_color.rgb, 0.50 + 0.32 * field_fold);
	carp *= 0.92 + 0.08 * cross_weave;
	// Subtle centre seam and darker drape near both edges.
	carp *= 1.0 - 0.16 * (1.0 - smoothstep(0.0, 0.085, band));
	carp *= 0.80 + 0.20 * smoothstep(0.0, 0.17, y);

	// Edge trim: dark binding, magenta woven band, inner pinstripe.
	float binding = 1.0 - smoothstep(0.012, 0.020, band);
	float trim_band = smoothstep(0.016, 0.028, band) * (1.0 - smoothstep(0.140, 0.158, band));
	float trim_center = 0.078;
	float trim_scale = 0.048;
	vec3 trim_col = mix(carpet_color.rgb * 0.82, carpet_accent.rgb, 0.62 + 0.22 * field_fold);
	carp = mix(carp, trim_col, trim_band);

	// Repeating lozenges along both edges. They follow the runner toward the viewer.
	float along = fract(y * 7.0 + 0.5) - 0.5;
	float lx = (band - trim_center) / trim_scale;
	float lozenge = abs(lx) + abs(along) * 0.50;
	float dia_outer = 1.0 - smoothstep(0.92, 1.00, lozenge);
	float dia_inner = 1.0 - smoothstep(0.32, 0.42, lozenge);
	vec3 dia_col = mix(carpet_accent.rgb, vec3(1.0, 0.84, 0.96), 0.38 + 0.20 * field_fold);
	carp = mix(carp, dia_col, dia_outer * trim_band * 0.92);
	carp = mix(carp, carpet_shadow.rgb * 0.85, dia_inner * trim_band * 0.86);
	// Tiny dot between two lozenges.
	vec2 dp = vec2((band - trim_center) / trim_scale, (fract(y * 7.0) - 0.5) * 1.0);
	float mid_dot = 1.0 - smoothstep(0.10, 0.18, length(vec2(dp.x * 1.15, abs(dp.y) - 0.36)));
	carp = mix(carp, carpet_accent.rgb * 1.10, mid_dot * trim_band * 0.80);

	float binding_col = 1.0 - smoothstep(0.0, 0.018, band);
	// The binding overlaps the trim slightly and gives the runner a clean outer edge.
	carp = mix(carp, mix(carpet_accent.rgb, vec3(1.0, 0.82, 0.93), 0.18), binding * 0.95);

	float pin = 1.0 - smoothstep(0.0035, 0.0075, abs(band - 0.168));
	carp = mix(carp, carpet_accent.rgb * 0.88, pin * 0.72);

	// Large, faint lozenges down the centre field.
	float cy = fract(y * 3.2 + 0.5) - 0.5;
	float centre_dia = abs(cx) / 0.30 + abs(cy) * 2.0;
	float centre_line = 1.0 - smoothstep(0.035, 0.070, abs(centre_dia - 0.80));
	float centre_fill = (1.0 - smoothstep(0.06, 0.14, abs(centre_dia - 0.42))) * 0.28;
	carp += carpet_accent.rgb * (centre_line * 0.24 + centre_fill * 0.34) * (1.0 - trim_band);

	// Light sheen on the carpet pile, strongest near the sconce.
	float sheen = exp(-ld * ld * 0.42) * flicker * light_intensity;
	carp += light_color.rgb * sheen * (0.10 + 0.10 * field_fold + 0.12 * binding);
	carp += vec3(1.0, 0.55, 0.85) * trim_band * dia_outer * sheen * 0.20;

	col = mix(col, carp, inside);

	// Gentle corner shading to match the wall vignette.
	float vig = smoothstep(0.62, 1.04, length((uv - vec2(0.5, 0.55)) * vec2(1.10, 0.70)));
	col = mix(col, vec3(0.050, 0.022, 0.100), vig * 0.45);

	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}
