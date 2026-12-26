shader_type canvas_item;

uniform sampler2D item_mask : hint_default_black, filter_linear, repeat_disable;
uniform bool use_mask = true;
uniform float preview_grayscale : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	if (use_mask) {
		COLOR.a *= texture(item_mask, UV).r;
	}
	float gray = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	COLOR.rgb = mix(COLOR.rgb, vec3(gray * 0.70), preview_grayscale);
}
