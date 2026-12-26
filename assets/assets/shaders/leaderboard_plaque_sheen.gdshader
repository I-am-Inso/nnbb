shader_type canvas_item;
render_mode blend_add;

// A narrow band of light crosses a podium plaque every `period` seconds; `phase` offsets the
// three places so their gleams never cross in step.
uniform vec4 tint : source_color = vec4(1.0, 0.86, 0.52, 1.0);
uniform float strength = 0.2;
uniform float period = 3.6;
uniform float phase = 0.0;

void fragment() {
	float t = fract(TIME / period + phase) * 1.9 - 0.45;
	float d = UV.x - t + (UV.y - 0.5) * 0.35;
	float band = exp(-d * d * 260.0);
	float edge = smoothstep(0.0, 0.2, UV.y) * smoothstep(1.0, 0.8, UV.y);
	COLOR = vec4(tint.rgb * band * edge * strength, 1.0);
}
