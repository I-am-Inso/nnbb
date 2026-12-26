shader_type canvas_item;
render_mode unshaded;

uniform sampler2D neutral_texture : source_color, filter_linear;

varying vec4 state_color;

void vertex() {
	state_color = COLOR;
}

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	vec4 neutral = texture(neutral_texture, UV);
	float radial = length(UV - vec2(0.5)) * 2.0;
	float progress = state_color.r;
	float reveal = 1.0 - smoothstep(progress * 1.14 - 0.07, progress * 1.14 + 0.02, radial);
	float gray = dot(neutral.rgb, vec3(0.299, 0.587, 0.114));
	vec3 dormant = mix(vec3(0.025), vec3(gray * 0.65), neutral.a);
	vec3 awakened = mix(vec3(0.025), art.rgb, art.a);
	vec3 color = mix(dormant, awakened, reveal);
	float rim = (1.0 - smoothstep(0.0, 0.065, abs(radial - progress))) * sin(progress * 3.14159265);
	color += vec3(0.75, 0.53, 0.22) * rim * 0.35 * state_color.g;
	COLOR = vec4(color, 1.0 - smoothstep(0.99, 1.0, radial));
}
