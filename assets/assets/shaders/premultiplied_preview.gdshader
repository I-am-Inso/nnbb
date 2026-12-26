shader_type canvas_item;
render_mode blend_mix;

// COLOR already holds the sampled texture in fragment(), so the tint has to come from the vertex.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

// Premultiplied sheets in menus: straight alpha, so an ancestor's fade also dims their light.
void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	float alpha = max(paint.a, max(paint.r, max(paint.g, paint.b)));
	COLOR = vec4(paint.rgb / max(alpha, 0.001), alpha) * tint;
}
