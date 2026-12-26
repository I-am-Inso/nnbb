shader_type canvas_item;

// Darkens a full-screen rect except a soft round pool of light at `centre` (the rect's UV, 0..1).
// The rect's own UV, not SCREEN_UV, so the pool stays put under every renderer and stretch mode.
uniform vec2 centre = vec2(0.5, 0.5);
uniform float radius = 0.08;
uniform float aspect = 0.5625;
uniform float dim : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 d = (UV - centre) * vec2(aspect, 1.0);
	float r = length(d);
	float hole = smoothstep(radius, radius * 2.4, r);
	COLOR = vec4(0.0, 0.0, 0.02, dim * mix(0.15, 1.0, hole));
}
