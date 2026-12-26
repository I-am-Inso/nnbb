shader_type canvas_item;
render_mode blend_premul_alpha;

uniform sampler2D block_mark : source_color, filter_linear, repeat_disable;
uniform float age = 0.0;
uniform bool still = false;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float edge = 0.5 - max(abs(p.x), abs(p.y));
	float pulse = still ? 0.65 : 0.65 + 0.25 * sin(age * TAU * 1.35);
	float rim = 1.0 - smoothstep(0.027, 0.055, edge);
	float glow = exp(-16.0 * edge);
	float shade = max(rim, 0.13 + glow * 0.23 * pulse);
	vec3 red = mix(vec3(0.29, 0.025, 0.056), vec3(0.95, 0.22, 0.23), max(rim, glow * pulse));
	vec2 mark_uv = p / 0.73 + vec2(0.5);
	vec4 mark = texture(block_mark, mark_uv);
	vec3 result = mark.rgb * mark.a + red * shade * (1.0 - mark.a);
	float alpha = mark.a + shade * (1.0 - mark.a);
	COLOR = vec4(result * COLOR.rgb * COLOR.a, alpha * COLOR.a);
}
