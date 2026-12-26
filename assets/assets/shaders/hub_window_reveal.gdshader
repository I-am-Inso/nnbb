// A still of one screen with a rounded window in it. Opening: the still lies over the next screen and the
// window grows from a hub panel to the whole screen. Closing: only the window of the still is kept, shrinking
// back into the panel over the hub. Distances are in the rect's own units, so the still may have any pixel size.
shader_type canvas_item;

uniform vec2 rect_size = vec2(1.0);
// x, y, width, height of the window.
uniform vec4 window = vec4(0.0);
uniform float corner = 10.0;
uniform float softness = 2.0;
uniform float inside_alpha = 0.0;
uniform float outside_alpha = 1.0;
// The still slides by this many units; samples it no longer covers are transparent.
uniform vec2 offset = vec2(0.0);

float rounded_box(vec2 p, vec2 half_size, float radius) {
	vec2 q = abs(p) - half_size + radius;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

void fragment() {
	vec2 p = UV * rect_size;
	float d = rounded_box(p - window.xy - window.zw * 0.5, window.zw * 0.5, corner);
	float inside = 1.0 - smoothstep(-softness, 0.0, d);
	vec2 uv = (p - offset) / rect_size;
	float covered = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	// The still is opaque; the mask alone sets the alpha (node modulate alpha is not applied).
	COLOR = vec4(texture(TEXTURE, clamp(uv, vec2(0.0), vec2(1.0))).rgb, mix(outside_alpha, inside_alpha, inside) * covered);
}
