shader_type canvas_item;
render_mode unshaded;

varying vec4 sprite_tint;

void vertex() {
	sprite_tint = COLOR;
}

void fragment() {
	// Sprite2D supplies the texture UV for its region. Sampling that UV directly
	// preserves the authored star, dust and chip pixels on Compatibility.
	vec4 sample_color = texture(TEXTURE, UV);
	// Remove sub-visible generation alpha noise so texture boundaries contribute
	// exactly zero. Keep the generated painterly interior and natural silhouette.
	sample_color.a = max(0.0, (sample_color.a - 0.035) / 0.965);
	COLOR = sample_color * sprite_tint;
}
