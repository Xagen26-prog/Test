shader_type canvas_item;
render_mode unshaded;

// Shared clock. The scene script advances it only while animations are not paused.
uniform float anim_time = 0.0;

uniform float seed = 1.0;
uniform vec2 brick_scale = vec2(5.0, 4.0);
uniform float mortar_width = 0.018;
uniform vec4 base_color : source_color = vec4(0.180, 0.086, 0.322, 1.0);
uniform vec4 highlight_color : source_color = vec4(0.420, 0.227, 0.690, 1.0);
uniform vec4 deep_color : source_color = vec4(0.078, 0.035, 0.141, 1.0);
uniform vec4 mortar_color : source_color = vec4(0.114, 0.055, 0.200, 1.0);
uniform vec2 light_pos = vec2(0.3828, 0.3796);
uniform float light_intensity = 0.95;
uniform vec4 light_color : source_color = vec4(0.608, 0.188, 1.000, 1.0);
uniform float flicker_speed = 6.5;
uniform float flicker_amount = 0.16;
uniform float vignette_strength = 0.78;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm2(vec2 p) {
	float v = 0.55 * value_noise(p);
	v += 0.45 * value_noise(p * 2.07 + vec2(13.1, 7.7));
	return v;
}

float fbm3(vec2 p) {
	float v = 0.52 * value_noise(p);
	v += 0.28 * value_noise(p * 2.03 + vec2(17.3, 9.2));
	v += 0.20 * value_noise(p * 4.11 + vec2(5.1, 23.7));
	return v;
}

void fragment() {
	vec2 uv = UV;

	// Brick grid. Rows are offset by half a block plus a small seeded jitter.
	vec2 p = uv * brick_scale;
	p.y += 0.22;
	float row = floor(p.y);
	float shift = 0.5 * mod(row, 2.0) + (hash21(vec2(row + 3.0, seed * 3.17)) - 0.5) * 0.28;
	p.x += shift;
	vec2 id = vec2(floor(p.x), row);
	vec2 f = fract(p);

	float rnd = hash21(id + seed * vec2(11.37, 5.91));
	float rnd2 = hash21(id * 1.73 + seed * vec2(2.41, 8.53));

	// Distance to the nearest joint, measured in brick-cell units on both axes.
	float ex = min(f.x, 1.0 - f.x) * brick_scale.x;
	float ey = min(f.y, 1.0 - f.y) * brick_scale.y;
	float edge = min(ex, ey);
	float mortar = 1.0 - smoothstep(mortar_width, mortar_width + 0.032, edge);

	// Stone surface: three octaves of mottling, two octaves of cracks, fine grain.
	vec2 sp = p * vec2(1.0, 0.86) + id * 7.13 + seed * 1.71;
	float mottle = fbm3(sp * 1.35);
	float patina = fbm2(sp * vec2(3.8, 5.2) + vec2(4.7, 1.9));
	float grain = value_noise(p * 19.0 + seed * 3.0 + id);

	float crack_noise = fbm2(p * vec2(1.55, 2.05) + id * 3.71 + seed * 0.93);
	float crack_line = 1.0 - smoothstep(0.0, 0.020, abs(crack_noise - 0.50));
	float crack_mask = step(0.54, rnd2) * smoothstep(mortar_width + 0.035, mortar_width + 0.15, edge);
	float crack = crack_line * crack_mask;

	// Per-block value and bevel.
	float tone = clamp(0.10 + rnd * 0.36 + mottle * 0.34, 0.0, 1.0);
	vec3 stone = mix(base_color.rgb, highlight_color.rgb, tone);
	stone *= 0.80 + 0.34 * patina;
	stone += vec3(0.035, 0.022, 0.060) * grain * (0.5 + rnd);

	float top_bevel = 1.0 - smoothstep(0.0, 0.085, f.y);
	float left_bevel = 1.0 - smoothstep(0.0, 0.070, f.x);
	float bottom_bevel = smoothstep(0.87, 1.0, f.y);
	float right_bevel = smoothstep(0.90, 1.0, f.x);
	float bevel_light = (top_bevel * 0.60 + left_bevel * 0.40) * (0.35 + 0.65 * rnd);
	stone += vec3(0.100, 0.070, 0.180) * bevel_light;
	stone *= 1.0 - 0.30 * (bottom_bevel * 0.68 + right_bevel * 0.32);

	// Dark seams and a soft ambient-occlusion falloff toward the joint.
	float seam_ao = 1.0 - smoothstep(mortar_width, mortar_width + 0.13, edge);
	stone *= 1.0 - 0.42 * seam_ao;
	stone *= 0.90;
	stone = mix(stone, deep_color.rgb * 0.82, crack * 0.88);

	float mortar_tex = 0.72 + 0.45 * patina + 0.10 * grain;
	vec3 col = mix(stone, mortar_color.rgb * mortar_tex, mortar);

	// Torch light: a tight flickering pool, a wide purple spill and a hot core.
	float t = anim_time;
	float flicker = 1.0 + flicker_amount * (
		sin(t * flicker_speed) * 0.52 +
		sin(t * flicker_speed * 2.17 + 1.3) * 0.30 +
		sin(t * flicker_speed * 0.41 + 0.7) * 0.30
	);
	vec2 lp = (uv - light_pos) * vec2(1.7777778, 1.0);
	float dist = length(lp);
	float spot = exp(-dist * dist * 8.5);
	float spill = exp(-dist * dist * 1.9);
	float hot = exp(-dist * dist * 25.0);

	col += light_color.rgb * spot * flicker * light_intensity * (0.12 + 0.22 * (0.5 + 0.5 * mottle));
	col += vec3(0.38, 0.15, 0.62) * spill * (0.10 + 0.08 * flicker) * light_intensity * (0.55 + 0.45 * patina);
	col += vec3(0.42, 0.22, 0.52) * hot * flicker * light_intensity * 0.55;

	// Top of the wall disappears into shadow, bottom is grounded by a soft gradient.
	col *= mix(0.58, 1.0, smoothstep(0.0, 0.24, uv.y));
	col *= 1.0 - 0.22 * smoothstep(0.80, 1.0, uv.y);

	// Vignette blends the corners toward the deepest palette color.
	float vig = smoothstep(0.34, 0.96, length((uv - vec2(0.5)) * vec2(1.16, 1.04)));
	col = mix(col, deep_color.rgb, vig * vignette_strength);

	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}
