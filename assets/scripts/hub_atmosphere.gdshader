shader_type canvas_item;

// Tunables (exposed as ShaderMaterial uniforms — adjustable in editor)
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.45;
uniform float vignette_softness : hint_range(0.1, 1.5) = 0.85;
uniform float warm_grade_r : hint_range(0.9, 1.2) = 1.04;
uniform float warm_grade_g : hint_range(0.9, 1.2) = 1.01;
uniform float warm_grade_b : hint_range(0.9, 1.2) = 0.96;
uniform float alcove_pulse_strength : hint_range(0.0, 0.25) = 0.06;
uniform float alcove_pulse_freq : hint_range(0.05, 2.0) = 0.35;
uniform vec2  alcove_center = vec2(0.5, 0.42);
uniform float alcove_radius : hint_range(0.05, 0.6) = 0.32;
uniform float candle_flicker : hint_range(0.0, 0.8) = 0.35;

float flicker_at(vec2 cell, float t) {
	float h = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	return sin(t * (5.0 + 3.0 * h) + h * 6.2832) * 0.6 + sin(t * (11.0 + 5.0 * h) + h * 17.0) * 0.4;
}

void fragment() {
	// 1. Sample base cathedral painting
	vec4 base = texture(TEXTURE, UV);

	// 2. Warm color grade (subtle, preserves painted lighting)
	base.rgb *= vec3(warm_grade_r, warm_grade_g, warm_grade_b);

	// 2b. Candle flicker: the painting's own warm highlights (flames, their halos and the
	// floor glints that answer them) breathe on a phase per ~50 px cell, so the candles
	// flicker apart. Corner phases are blended so a flame crossing a cell edge shows no seam.
	// Main sets candle_flicker to 0 under reduced motion; skip the work then.
	float warm = candle_flicker > 0.0 ? smoothstep(0.30, 0.75, base.r) * smoothstep(0.05, 0.25, base.r - base.b) : 0.0;
	// Most of the painting is not warm; its pixels skip the twelve sines (their result would be 1.0).
	if (warm > 0.0) {
		vec2 g = UV * vec2(14.0, 25.0);
		vec2 c0 = floor(g);
		vec2 w = smoothstep(0.0, 1.0, fract(g));
		float f00 = flicker_at(c0, TIME);
		float f10 = flicker_at(c0 + vec2(1.0, 0.0), TIME);
		float f01 = flicker_at(c0 + vec2(0.0, 1.0), TIME);
		float f11 = flicker_at(c0 + vec2(1.0, 1.0), TIME);
		float f = mix(mix(f00, f10, w.x), mix(f01, f11, w.x), w.y);
		base.rgb *= 1.0 + warm * candle_flicker * f;
	}

	// 3. Pulsing alcove glow — additive warm light at alcove_center
	float dist_to_alcove = distance(UV, alcove_center);
	float alcove_falloff = smoothstep(alcove_radius, 0.0, dist_to_alcove);
	float pulse = (sin(TIME * alcove_pulse_freq * 6.2832) * 0.5 + 0.5);
	vec3 warm_light = vec3(1.0, 0.78, 0.45) * pulse * alcove_pulse_strength * alcove_falloff;
	base.rgb += warm_light;

	// 4. Vignette — radial darkening from edges
	vec2 vignette_uv = UV * 2.0 - vec2(1.0);
	float vignette_d = dot(vignette_uv, vignette_uv);
	float vignette_factor = 1.0 - smoothstep(vignette_softness - 0.6, vignette_softness, vignette_d) * vignette_strength;
	base.rgb *= vignette_factor;

	// Fold the two removed full-screen navy scrims (HubScrimBase a0.13 +
	// HubScrimBottom a0.28, which only dimmed this backdrop) into the shader.
	// The shader owns COLOR so node modulate can't carry the dim. Math-exact:
	// combined = bg*(0.87*0.72) + navy*(0.13*0.72 + 0.28), navy = (0.012,0.018,0.035).
	base.rgb = base.rgb * 0.6264 + vec3(0.004483, 0.006725, 0.013076);

	COLOR = base;
}
