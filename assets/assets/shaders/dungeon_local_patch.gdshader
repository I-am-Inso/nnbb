// Local material swatches need a broad feather; the shared UI circle mask has a hard rim.
shader_type canvas_item;
render_mode blend_mix;

void fragment() {
	vec2 edge = min(UV, 1.0 - UV);
	float feather = smoothstep(0.0, 0.18, min(edge.x, edge.y));
	COLOR.a *= feather;
}
