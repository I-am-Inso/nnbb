shader_type canvas_item;

// Draws what is already on screen under this rect in shades of grey, dimmed; used to veil a
// Premium-only window for players without Premium.
uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float brightness : hint_range(0.0, 1.0) = 0.55;

void fragment() {
	vec3 under = texture(screen_texture, SCREEN_UV).rgb;
	float gray = dot(under, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(vec3(gray * brightness), 1.0);
}
