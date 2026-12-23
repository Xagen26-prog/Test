shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float anim_time = 0.0;

uniform float time_scale = 1.0;
uniform float seed = 3.0;
uniform vec4 flame_color_core : source_color = vec4(0.965, 0.910, 1.000, 1.0);
uniform vec4 flame_color_edge : source_color = vec4(0.651, 0.231, 1.000, 1.0);
uniform float flame_width = 0.40;
uniform float flame_height = 0.86;
uniform float glow_amount = 0.55;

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
	return 0.58 * value_noise(p) + 0.42 * value_noise(p * 2.07 + vec2(11.3, 5.9));
}

float fbm3(vec2 p) {
	float v = 0.52 * value_noise(p);
	v += 0.28 * value_noise(p * 2.03 + vec2(17.3, 9.2));
	v += 0.20 * value_noise(p * 4.09 + vec2(4.1, 21.7));
	return v;
}

void fragment() {
	// h_raw is 0 at the wick (UV.y = 0.94) and grows upward.
	float h_raw = (0.94 - UV.y) / flame_height;
	if (h_raw < -0.03 || h_raw > 1.04) {
		discard;
	}
	float h = clamp(h_raw, 0.0, 1.0);
	float x = (UV.x - 0.5) * 2.0;
	float t = anim_time * time_scale + seed * 1.37;

	// Domain-warped turbulence. Three octaves drive the centre line and the surface.
	float warp_a = fbm3(vec2(x * 1.7 + seed * 1.9, h * 2.5 - t * 1.45));
	float warp_b = fbm2(vec2(x * 3.4 - seed * 0.8 + warp_a * 0.8, h * 4.8 - t * 2.30));
	float warp_c = value_noise(vec2(x * 6.0 + seed, h * 8.5 - t * 3.2));

	// Centre line waves and drifts most near the tip.
	float wobble = sin(t * 2.25 + h * 5.2 + seed * 0.7) * 0.080 * h;
	float centre = wobble + (warp_a - 0.5) * 0.26 * h;

	// Teardrop envelope: narrow at the wick, widest low down, tapering to the tip.
	float body = pow(max(1.0 - h, 0.0), 0.58);
	float taper = mix(0.56, 1.0, smoothstep(0.0, 0.28, h));
	float width = max(flame_width * body * taper, 0.012);

	// Ragged tip and licking edges.
	float lick = (warp_b - 0.5) * 0.48 + (warp_c - 0.5) * 0.16;
	float d = abs(x - centre) / width + lick * (0.45 + 0.55 * h);

	// Shape mask. base_fade pins the fire to the bowl; tip_fade tears the top.
	float base_fade = smoothstep(-0.01, 0.055, h_raw);
	float tip_fade = 1.0 - smoothstep(0.90, 1.02, h_raw);
	float shape = 1.0 - smoothstep(0.60, 1.04, d);
	shape *= base_fade * tip_fade;

	// Core intensity: brightest low in the flame, broken into tongues by the noise.
	float core_warp = (warp_b - 0.5) * 0.55 + (warp_a - 0.5) * 0.25;
	float core_dist = d + core_warp + 0.18 * h;
	float core = 1.0 - smoothstep(0.10, 0.68, core_dist);
	core *= (1.0 - smoothstep(0.22, 0.78, h));
	core = clamp(core * 1.12, 0.0, 1.0);

	// Mid layer gives the flame its saturated violet body.
	float mid = 1.0 - smoothstep(0.25, 0.92, core_dist);
	mid *= (1.0 - smoothstep(0.42, 0.96, h));

	float flicker = 0.92 + 0.08 * sin(t * 6.1) * sin(t * 2.7 + 0.9);
	float body_alpha = smoothstep(0.02, 0.46, shape) * flicker;

	// Soft violet halo around the lower two thirds of the flame.
	vec2 hp = vec2(x - centre * 0.45, (UV.y - 0.58) * 1.35);
	float halo = exp(-dot(hp, hp) * 6.5) * glow_amount;
	halo *= 0.80 + 0.20 * flicker;
	halo *= 1.0 - smoothstep(0.84, 1.0, UV.y);
	halo *= smoothstep(0.02, 0.16, UV.y);

	vec3 edge_col = flame_color_edge.rgb;
	vec3 body_col = mix(edge_col, flame_color_core.rgb, clamp(mid * 0.45 + core * 0.55, 0.0, 1.0));
	body_col += vec3(0.10, 0.03, 0.16) * core;
	body_col = mix(edge_col * 1.05, body_col, smoothstep(0.05, 0.42, shape));

	float alpha = clamp(body_alpha + halo * (1.0 - body_alpha), 0.0, 1.0);
	// Halo uses the edge color; where the body exists its brighter color dominates.
	vec3 col = mix(edge_col * 0.92, body_col, clamp(body_alpha / max(alpha, 0.0001), 0.0, 1.0));

	if (alpha < 0.004) {
		discard;
	}
	COLOR = vec4(col, alpha);
}
