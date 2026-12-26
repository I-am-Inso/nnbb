shader_type canvas_item;

// Warm radial alcove glow behind the hub portrait medallion.
// Soft amber falloff from center, gently pulsed via TIME for slow ambient breathing.
// Used by HubBgGlowRect (320x320 ColorRect, mouse_filter IGNORE, behind the portrait stack).

uniform vec4 glow_color : source_color = vec4(1.0, 0.72, 0.32, 1.0);
uniform float intensity : hint_range(0.0, 0.6) = 0.20;
uniform float pulse_freq : hint_range(0.05, 2.0) = 0.42;
uniform float pulse_amplitude : hint_range(0.0, 0.5) = 0.18;
uniform float falloff_softness : hint_range(0.05, 0.6) = 0.50;

void fragment() {
	// Distance from rect center (UV 0..1).
	vec2 d = UV - vec2(0.5);
	float r = length(d);
	// Soft circular falloff: 1.0 at center, 0.0 at radius == falloff_softness.
	float falloff = 1.0 - smoothstep(0.0, falloff_softness, r);
	// Gentle breathing pulse.
	float pulse = 1.0 + sin(TIME * pulse_freq * 6.2832) * pulse_amplitude;
	float a = intensity * falloff * pulse;
	COLOR = vec4(glow_color.rgb, a);
}
