shader_type canvas_item;
render_mode unshaded;

uniform sampler2D atlas : filter_linear, repeat_disable;
uniform int layer = 0;
uniform bool quiet = false;
uniform bool failure = false;
uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform float release : hint_range(0.0, 1.0) = 0.0;
uniform vec2 release_origin = vec2(0.5);

vec4 paint(vec2 uv, vec2 tile) {
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	return texture(atlas, (clamp(uv, vec2(0.003), vec2(0.997)) + tile) * 0.5) * inside.x * inside.y;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float t = quiet ? 0.0 : TIME;
	vec4 ink;
	if (layer == 0) {
		// Wires wrap the card, with broken stretches and a separate drifting smoke pass.
		float angle = atan(p.y, p.x);
		float radius = pow(pow(abs(p.x), 4.0) + pow(abs(p.y), 4.0), 0.25);
		float wire = 0.0;
		for (int i = 0; i < 3; i++) {
			float seed = float(i) * 2.0944;
			float course = 0.82 + 0.04 * sin(angle * 5.0 + seed + t * 0.8)
				+ 0.035 * sin(angle * 9.0 + seed - t * 0.56);
			float gap = smoothstep(-0.3, 0.6, sin(angle * 3.0 + seed - t * 0.47));
			float d = abs(radius - course);
			wire += (exp(-d * 310.0) + 0.22 * exp(-d * 83.0)) * gap;
		}
		vec2 drift = vec2(sin(UV.y * 9.0 + t * 0.55), cos(UV.x * 7.0 - t * 0.4)) * 0.014;
		vec4 sparks = paint(UV + drift, vec2(0.0));
		vec4 smoke = paint(UV - drift, vec2(1.0, 0.0));
		float perimeter = smoothstep(0.51, 0.76, radius) * (1.0 - smoothstep(0.91, 1.0, radius));
		float light = wire * 0.56 + (smoke.a * 0.45 + sparks.a * 0.88) * perimeter;
		ink = vec4(mix(vec3(0.52, 0.26, 0.07), vec3(1.0, 0.82, 0.46), clamp(light, 0.0, 1.0)),
			clamp(light * (quiet ? 0.45 : 0.9 + charge * 0.38), 0.0, 0.9));
	} else if (layer == 1) {
		// A widening pool of tarnished light moves beneath the selected label.
		float depth = abs(p.x) + abs(p.y) * 0.34;
		float fill = 1.0 - smoothstep(charge * 1.28 - 0.29, charge * 1.28 + 0.12, depth);
		float folds = sin(p.x * 13.0 - t * 4.0 + sin(p.y * 7.0 + t) * 1.8) * 0.5 + 0.5;
		vec4 smoke = paint(UV + vec2(0.035 * sin(p.y * 4.0 + t), 0.0), vec2(1.0, 0.0));
		float bevel = 1.0 - smoothstep(0.80, 0.99, max(abs(p.x), abs(p.y)));
		ink = vec4(mix(vec3(0.19, 0.09, 0.025), vec3(0.75, 0.44, 0.13), folds * 0.45 + smoke.a * 0.40),
			fill * bevel * (0.42 + charge * 0.32));
	} else {
		vec2 tile = vec2(failure ? 1.0 : 0.0, 1.0);
		float spread = mix(0.30, 1.85, 1.0 - pow(1.0 - release, 3.0));
		vec4 burst = paint(0.5 + (UV - release_origin) / spread, tile);
		ink = vec4(burst.rgb, burst.a * (1.0 - smoothstep(0.12, 1.0, release)));
	}
	COLOR *= ink;
}
