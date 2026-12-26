// Luminance-based alpha cut for orb textures.
// Keeps the bright orb interior (glass/ball) fully opaque while fading out
// dark background pixels so the baked shop panel doesn't show a dark square
// around each orb. Uses MAX(R,G,B) instead of luminance so saturated-colour
// orbs (pure red, deep purple) keep their interior — luminance alone would
// falsely cut dark-but-saturated colours.
shader_type canvas_item;

uniform float cut_threshold_lo : hint_range(0.0, 1.0) = 0.05;
uniform float cut_threshold_hi : hint_range(0.0, 1.0) = 0.18;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float brightness = max(c.r, max(c.g, c.b));
	float alpha_mult = smoothstep(cut_threshold_lo, cut_threshold_hi, brightness);
	COLOR = vec4(c.rgb, c.a * alpha_mult);
}
