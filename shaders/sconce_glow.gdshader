shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float anim_time = 0.0;

uniform float seed = 1.0;
uniform float intensity = 0.42;
uniform float glow_radius = 0.80;
uniform vec4 inner_color : source_color = vec4(0.776, 0.420, 1.000, 1.0);
uniform vec4 outer_color : source_color = vec4(0.478, 0.149, 0.800, 1.0);
uniform float flicker_speed = 6.5;
uniform float flicker_amount = 0.14;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}

	float t = anim_time * flicker_speed;
	float flicker = 1.0 + flicker_amount * (
		sin(t + seed) * 0.52 +
		sin(t * 2.13 + 1.7 + seed * 0.3) * 0.30 +
		sin(t * 0.37 + 0.7) * 0.25
	);

	// Two lobes: a compact hot centre and a broad soft spill.
	float core = exp(-r * r * 11.0) * 0.62;
	float spill = exp(-r * r * 3.1) * 0.38;
	float falloff = 1.0 - smoothstep(glow_radius * 0.70, 1.0, r);
	float alpha = clamp((core + spill) * falloff * intensity * flicker, 0.0, 1.0);

	vec3 col = mix(outer_color.rgb, inner_color.rgb, exp(-r * r * 5.5));
	if (alpha < 0.003) {
		discard;
	}
	COLOR = vec4(col, alpha);
}
