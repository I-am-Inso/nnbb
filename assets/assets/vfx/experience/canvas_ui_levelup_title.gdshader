shader_type canvas_item;
render_mode unshaded, blend_mix;

// Forged-gold lettering. Glyph fills are drawn in pure white and become graded metal here; outlines and
// shadows are drawn in their own dark colours and pass through untouched.
uniform vec4 text_rect = vec4(0.0, 0.0, 100.0, 100.0);
uniform float sweep = -1.0;
uniform float heat : hint_range(0.0, 1.0) = 0.0;

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec4 c = COLOR;
	if (c.r > 0.97 && c.g > 0.97 && c.b > 0.97) {
		float t = clamp((local_pos.y - text_rect.y) / max(text_rect.w, 1.0), 0.0, 1.0);
		vec3 top = vec3(1.0, 0.95, 0.74);
		vec3 mid = vec3(1.0, 0.78, 0.34);
		vec3 low = vec3(0.80, 0.46, 0.15);
		vec3 metal = t < 0.52 ? mix(top, mid, smoothstep(0.0, 0.52, t)) : mix(vec3(0.93, 0.62, 0.22), low, smoothstep(0.52, 1.0, t));
		// Polished horizon where the two forged halves meet.
		metal += vec3(1.0, 0.86, 0.52) * exp(-pow((t - 0.53) / 0.035, 2.0)) * 0.55;
		float x = (local_pos.x - text_rect.x) / max(text_rect.z, 1.0);
		float band = x - sweep + (t - 0.5) * 0.35;
		metal += vec3(1.0, 0.97, 0.88) * exp(-pow(band / 0.075, 2.0)) * 0.95;
		// Fresh from the forge: the letters cool from white-hot to gold.
		metal = mix(metal, vec3(1.0, 0.97, 0.90), heat * 0.85);
		c.rgb = metal;
	}
	COLOR = c;
}
