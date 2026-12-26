shader_type canvas_item;

// Rare and legendary frames: a slow band of warm light crosses only the ring's own opaque pixels.
uniform vec4 tint : source_color = vec4(1.0, 0.86, 0.52, 1.0);
uniform float strength = 0.4;
uniform float period = 4.2;

void fragment() {
	float t = fract(TIME / period) * 1.9 - 0.45;
	float d = UV.x - t + (UV.y - 0.5) * 0.35;
	float band = exp(-d * d * 180.0);
	COLOR.rgb += tint.rgb * band * strength * COLOR.a;
}
