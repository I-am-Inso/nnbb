shader_type canvas_item;
render_mode blend_premul_alpha;

uniform sampler2D stun_star : source_color, filter_linear, repeat_disable;
uniform sampler2D silence_seal : source_color, filter_linear, repeat_disable;
uniform float stun_age = -1.0;
uniform float silence_age = -1.0;
uniform bool still = false;

vec4 paint(sampler2D art, vec2 uv, float opacity) {
	vec4 ink = texture(art, uv);
	float inside = step(0.0, uv.x) * step(0.0, uv.y) * step(uv.x, 1.0) * step(uv.y, 1.0);
	ink.a *= inside * opacity;
	return vec4(ink.rgb * ink.a, ink.a);
}

vec4 over(vec4 back, vec4 front) {
	return front + back * (1.0 - front.a);
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(1.78, 1.0);
	vec4 ink = vec4(0.0);
	if (silence_age >= 0.0) {
		float t = still ? 0.4 : silence_age;
		float close = 1.0 - exp(-12.0 * t);
		float breathe = still ? 0.0 : 0.025 * sin(8.0 * t);
		vec2 span = vec2(1.24, 0.80) * (mix(1.26, 0.82, close) + breathe);
		vec2 seal_uv = (p - vec2(0.0, 0.08)) / span + vec2(0.5);
		ink = paint(silence_seal, seal_uv, mix(0.65, 1.0, close));
		ink.rgb += ink.a * vec3(0.16, 0.09, 0.20);
	}
	if (stun_age >= 0.0) {
		float t = still ? 0.0 : stun_age;
		for (int i = 0; i < 3; i++) {
			float angle = t * TAU * 1.08 + float(i) * TAU / 3.0;
			float depth = 0.5 + 0.5 * sin(angle);
			vec2 center = vec2(0.58 * cos(angle), 0.16 * sin(angle));
			vec2 delta = p - center;
			float turn = 0.31 * sin(angle);
			mat2 rotation = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
			vec2 star_uv = rotation * delta / mix(0.41, 0.53, depth) + vec2(0.5);
			vec4 spark = paint(stun_star, star_uv, mix(0.80, 1.0, depth));
			spark.rgb *= 1.24;
			ink = over(ink, spark);
		}
	}
	COLOR = vec4(ink.rgb * COLOR.rgb * COLOR.a, ink.a * COLOR.a);
}
