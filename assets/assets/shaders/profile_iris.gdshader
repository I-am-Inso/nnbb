// The profile window's iris: a still of one screen with a soft circular hole (keep_inside = false: the hub
// around a widening opening) or only the circle kept (keep_inside = true: the profile closing into the
// medallion). Distances are in the rect's own units, so the still may have any pixel size.
shader_type canvas_item;

uniform vec2 rect_size = vec2(1.0);
uniform vec2 center = vec2(0.0);
uniform float radius = 0.0;
uniform float softness = 14.0;
uniform bool keep_inside = false;
uniform float fade = 1.0;

void fragment() {
	float inside = 1.0 - smoothstep(radius - softness, radius, distance(UV * rect_size, center));
	// The framebuffer's alpha is whatever the last blend left there; the still itself is opaque, so the
	// mask and `fade` alone set the alpha (node modulate alpha is not applied).
	COLOR.a = (keep_inside ? inside : 1.0 - inside) * fade;
}
