shader_type canvas_item;

// Recolor the painted violet threads while preserving the worn gold metal.
uniform vec4 rarity_color : source_color = vec4(0.65, 0.45, 0.95, 1.0);
uniform float motion_amount : hint_range(0.0, 1.0) = 0.0;
uniform float reveal_strength : hint_range(0.0, 1.0) = 0.0;
uniform float reveal_progress = -1.0;
uniform float ordinary : hint_range(0.0, 1.0) = 1.0;
varying vec4 item_color;

void vertex() {
	item_color = COLOR;
}

void fragment() {
	vec4 painted = texture(TEXTURE, UV);
	float violet = smoothstep(0.04, 0.22, min(painted.r, painted.b) - painted.g);
	float brightness = max(painted.r, max(painted.g, painted.b));
	vec3 rgb = mix(painted.rgb, rarity_color.rgb * brightness, violet);
	float flow = sin((UV.x + UV.y) * 18.0 - TIME * 1.3) * 0.5 + 0.5;
	float breath = 1.0 + flow * 0.20 * motion_amount;
	float sweep = exp(-pow((UV.x + UV.y - reveal_progress * 2.6 + 0.3) * 9.0, 2.0));
	rgb *= mix(0.62, breath, 1.0 - ordinary) + reveal_strength * (0.30 + violet * 0.8 + sweep * 1.15);
	COLOR = vec4(rgb, painted.a) * item_color;
}
