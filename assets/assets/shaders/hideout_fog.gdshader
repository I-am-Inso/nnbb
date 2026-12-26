shader_type canvas_item;

// Low hideout fog: two drifting octaves of a seamless noise, thickest along the floor.
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform vec4 fog_color : source_color = vec4(0.55, 0.55, 0.6, 0.25);
// Drift in UV per second; zero under reduced motion.
uniform vec2 drift = vec2(0.008, 0.0);

void fragment() {
	vec2 uv = UV * vec2(1.0, 1.7);
	float a = texture(noise_tex, uv * 0.65 + drift * TIME).r;
	float b = texture(noise_tex, uv * 1.35 - vec2(drift.x * 1.6, drift.y + 0.002) * TIME + vec2(0.37, 0.11)).r;
	float wisps = smoothstep(0.32, 0.86, a * 0.62 + b * 0.38);
	float floor_band = smoothstep(0.42, 0.96, UV.y);
	COLOR = vec4(fog_color.rgb, fog_color.a * wisps * (0.25 + 0.75 * floor_band));
}
