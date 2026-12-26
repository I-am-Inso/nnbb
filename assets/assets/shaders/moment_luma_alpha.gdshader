shader_type canvas_item;

// Moment plates are painted on black for additive use. Brightness becomes coverage here,
// so a plate can sit over the scene as a solid object instead of adding light.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 plate = texture(TEXTURE, UV);
	float cover = max(plate.r, max(plate.g, plate.b));
	COLOR = vec4(plate.rgb / max(cover, 0.001), smoothstep(0.04, 0.55, cover)) * tint;
}
