shader_type canvas_item;
render_mode unshaded;

uniform float anim_time = 0.0;

uniform float sway_speed = 1.25;
uniform float sway_strength = 0.028;
uniform float seed = 1.0;
uniform float aspect_ratio = 0.459;
uniform float notch_depth = 0.23;
uniform float trim_width = 0.034;
uniform vec4 cloth_color : source_color = vec4(0.290, 0.110, 0.471, 1.0);
uniform vec4 cloth_shadow_color : source_color = vec4(0.176, 0.055, 0.310, 1.0);
uniform vec4 trim_color : source_color = vec4(0.722, 0.549, 0.353, 1.0);
uniform vec4 trim_shadow_color : source_color = vec4(0.541, 0.427, 0.231, 1.0);
uniform vec4 cross_color : source_color = vec4(0.851, 0.722, 1.000, 1.0);

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	vec2 h = fract(i * vec2(127.1, 311.7) + 0.37);
	h += dot(h, h + 34.23);
	float a = fract(h.x * h.y);
	vec2 h2 = fract((i + vec2(0.0, 1.0)) * vec2(127.1, 311.7) + 0.37);
	h2 += dot(h2, h2 + 34.23);
	float c = fract(h2.x * h2.y);
	vec2 h3 = fract((i + vec2(1.0, 0.0)) * vec2(127.1, 311.7) + 0.37);
	h3 += dot(h3, h3 + 34.23);
	float b = fract(h3.x * h3.y);
	vec2 h4 = fract((i + vec2(1.0, 1.0)) * vec2(127.1, 311.7) + 0.37);
	h4 += dot(h4, h4 + 34.23);
	float d = fract(h4.x * h4.y);
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float sd_box(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

void fragment() {
	// u is shifted by two wind waves; the sway grows toward the free lower edge.
	float t = anim_time * sway_speed;
	float bend = pow(clamp(UV.y, 0.0, 1.0), 1.45);
	float wind = sin(t + UV.y * 4.6 + seed * 1.7) * 0.66;
	wind += sin(t * 0.63 + UV.y * 7.9 + 1.4 + seed) * 0.34;
	float u = UV.x + wind * sway_strength * bend;

	float halfw = aspect_ratio * 0.5;
	vec2 q = vec2((u - 0.5) * aspect_ratio, UV.y);
	float ax = abs(q.x);

	// Cloth SDF: straight sides and a swallow-tail cut at the bottom.
	float bottom = 1.0 - notch_depth * (1.0 - clamp(ax / halfw, 0.0, 1.0));
	float d_side = halfw - ax;
	float d_bottom = bottom - UV.y;
	float d_edge = min(d_side, d_bottom);

	const float AA = 0.0045;
	float cloth = smoothstep(-AA, AA, d_edge);

	// Vertical folds. The phase follows the swaying u coordinate.
	float fold_phase = (u - 0.5) * 19.5 + sin(UV.y * 3.1 + t * 0.65) * 0.65 + seed * 2.3;
	float fold = 0.5 + 0.5 * sin(fold_phase);
	float fold_soft = smoothstep(0.10, 0.90, fold);
	float fine_fold = 0.5 + 0.5 * sin(fold_phase * 2.4 + UV.y * 4.0 + 0.8);
	float weave = value_noise(vec2(u * 150.0, UV.y * 95.0));

	vec3 col = mix(cloth_shadow_color.rgb, cloth_color.rgb, 0.26 + 0.74 * fold_soft);
	col *= 0.84 + 0.20 * smoothstep(0.0, 0.42, UV.y);
	col *= 0.90 + 0.10 * fine_fold;
	col *= 0.96 + 0.08 * weave;
	// Drape pulls darker next to the stitched edges.
	col *= 1.0 - 0.20 * (1.0 - smoothstep(0.0, 0.050, d_edge));

	// Gold trim band around the cloth edge.
	float trim_mask = (1.0 - smoothstep(trim_width - 0.0032, trim_width + 0.0032, max(d_edge, 0.0))) * cloth;
	float gold_grad = clamp(0.32 + 0.48 * fold_soft + 0.22 * (0.5 + 0.5 * sin(fold_phase * 3.0 + UV.y * 5.0)), 0.0, 1.0);
	vec3 gold = mix(trim_shadow_color.rgb, trim_color.rgb, gold_grad);
	// A thin dark stitch line separates the band from the cloth.
	gold *= 0.92 + 0.12 * smoothstep(0.0, trim_width, max(d_edge, 0.0));
	gold += vec3(0.16, 0.11, 0.05) * pow(fold_soft, 5.0);

	// Inner pinstripe.
	float pin_dist = abs(d_edge - (trim_width + 0.021));
	float pin_mask = (1.0 - smoothstep(0.0020, 0.0048, pin_dist)) * cloth * 0.85;

	// Latin cross.
	float vbar = sd_box(q - vec2(0.0, 0.432), vec2(0.048, 0.238));
	float hbar = sd_box(q - vec2(0.0, 0.350), vec2(0.166, 0.043));
	float cross_sd = min(vbar, hbar);
	const float CAA = 0.005;
	float cross_outer = 1.0 - smoothstep(-CAA, CAA, cross_sd);

	float inset = 0.012;
	float cross_inner = 1.0 - smoothstep(-inset - CAA, -inset + CAA, cross_sd);
	// Slightly softened inner fill looks like beveled metal rather than a flat rectangle.
	cross_inner *= 0.94 + 0.06 * smoothstep(-0.11, 0.02, cross_sd);
	float cross_border = cross_outer * (1.0 - cross_inner);

	// Shadow cast by the raised cross onto the fabric (down and to the right).
	float sv = sd_box(q - vec2(0.012, 0.447), vec2(0.048, 0.238));
	float sh = sd_box(q - vec2(0.012, 0.365), vec2(0.166, 0.043));
	float cross_shadow = (1.0 - smoothstep(-0.020, 0.026, min(sv, sh))) * (1.0 - cross_outer);
	col *= 1.0 - 0.24 * cross_shadow;

	// Cross fill: pale lavender with a top-left sheen and a subtle embossed core.
	vec3 cross_fill = mix(cross_color.rgb * 0.86, cross_color.rgb * 1.04, 0.35 + 0.55 * (0.5 - 0.5 * q.y / 0.48));
	cross_fill += vec3(0.16, 0.14, 0.20) * (1.0 - smoothstep(0.0, 0.12, abs(q.x - 0.5 * 0.048))) * 0.35;
	cross_fill *= 0.92 + 0.12 * fold_soft;
	cross_fill += vec3(0.14, 0.10, 0.20) * smoothstep(-0.030, -0.012, cross_sd) * cross_inner;

	// Gold outline around both bars.
	vec3 cross_gold = mix(trim_shadow_color.rgb, trim_color.rgb, 0.42 + 0.42 * fold_soft);
	cross_gold += vec3(0.16, 0.12, 0.07) * pow(fold_soft, 4.0);

	// Compose cloth -> pinstripe -> trim -> cross shadow -> cross.
	col = mix(col, trim_color.rgb * (0.72 + 0.26 * gold_grad), pin_mask);
	col = mix(col, gold, trim_mask);
	col = mix(col, cross_gold, cross_border);
	col = mix(col, cross_fill, cross_inner);

	// Center rosette on the crossbar: gold ring, lavender enamel, pale highlight.
	float rosette_r = length(q - vec2(0.0, 0.350));
	float rosette_outer = 1.0 - smoothstep(0.028, 0.035, rosette_r);
	col = mix(col, mix(trim_shadow_color.rgb, trim_color.rgb, 0.62 + 0.30 * fold_soft), rosette_outer * cross_inner * 0.95);
	float rosette_mid = 1.0 - smoothstep(0.017, 0.022, rosette_r);
	col = mix(col, cross_color.rgb * 1.06, rosette_mid * cross_inner);
	float rosette_dot = 1.0 - smoothstep(0.006, 0.010, rosette_r);
	col = mix(col, vec3(1.0, 0.94, 1.0), rosette_dot * cross_inner);

	if (cloth < 0.006) {
		discard;
	}
	COLOR = vec4(max(col, vec3(0.0)), clamp(cloth, 0.0, 1.0));
}
