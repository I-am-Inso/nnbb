shader_type canvas_item;
render_mode unshaded;

uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform float release : hint_range(0.0, 1.0) = 0.0;
uniform float travel : hint_range(0.0, 1.0) = 0.0;
uniform float quiet : hint_range(0.0, 1.0) = 0.0;

float seal_light(vec2 uv, vec2 center) {
	vec2 d = uv - center;
	float core = exp(-dot(d, d) * 105.0);
	float vein = exp(-abs(d.y + 0.12 * sin(d.x * 27.0)) * 125.0)
		* exp(-abs(d.x) * 13.0);
	return core * 0.64 + vein * 0.35;
}

void fragment() {
	vec2 origin = vec2(0.5, 0.34);
	float spread = mix(0.23, 0.0, travel);
	float seals = seal_light(UV, origin - vec2(spread, 0.0))
		+ seal_light(UV, origin + vec2(spread, 0.0));
	float r = length(UV - origin);
	float ring = exp(-abs(r - mix(0.025, 0.30, release)) * 74.0)
		* (1.0 - release) * smoothstep(0.0, 0.10, release);
	float ember = 0.0;
	for (int i = 0; i < 12; i++) {
		float f = float(i);
		float angle = f * 2.399963;
		vec2 dir = vec2(cos(angle), sin(angle));
		vec2 at = origin + dir * release * (0.12 + fract(f * 0.3819) * 0.23);
		ember += (1.0 - smoothstep(0.001, 0.005, length(UV - at))) * (1.0 - release);
	}
	float motion = 1.0 - quiet;
	float energy = seals * charge * mix(0.19, 0.52, motion)
		+ (ring * 0.33 + ember * smoothstep(0.0, 0.05, release) * 0.45) * motion;
	COLOR = vec4(mix(vec3(0.71, 0.26, 0.065), vec3(1.0, 0.76, 0.32), clamp(energy * 1.6, 0.0, 1.0)),
		clamp(energy, 0.0, 0.64));
}
