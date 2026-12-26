shader_type canvas_item;
render_mode unshaded;

uniform sampler2D currents : filter_linear, repeat_enable;
uniform bool has_currents = false;
uniform vec2 hero_uv = vec2(0.5, 0.45);
uniform float aspect = 0.5625;
uniform float elapsed = 0.0;
uniform float surge : hint_range(0.0, 1.0) = 0.0;
uniform float suction : hint_range(0.0, 1.0) = 0.0;

float mineral(vec2 uv, float fallback) {
	return has_currents ? texture(currents, uv).r : fallback;
}

void fragment() {
	vec2 screen_p = UV - hero_uv;
	screen_p.x *= aspect;
	float r = length(screen_p);
	float angle = atan(screen_p.y, screen_p.x + 0.00001);

	// Each wall sheds its own painted front; the overhanging crests collide in the middle.
	vec2 centered = (UV - vec2(0.5)) * 2.0;
	float t = elapsed;
	float grain = mineral(UV * vec2(1.07, 1.38) + vec2(t * 0.12, -t * 0.16), 0.23);
	float side = abs(centered.x + sin(centered.y * 5.1 + t * 3.9) * 0.20);
	float end_wall = abs(centered.y + sin(centered.x * 6.2 - t * 3.1) * 0.21);
	float flank = max(side + 0.065, end_wall);
	float teeth = grain * 0.32 + sin(centered.x * 12.0 - centered.y * 11.0 + t * 2.4) * 0.060;
	float edge = 1.31 - surge * 1.71;
	float depth = flank + teeth - edge;
	float dark = smoothstep(-0.08, 0.11, depth);
	float crest = (1.0 - smoothstep(0.025, 0.19, abs(depth + grain * 0.11)))
		* smoothstep(0.04, 0.22, surge) * (1.0 - smoothstep(0.81, 1.0, surge));
	float grain_edge = smoothstep(0.10, 0.44, grain);
	vec3 color = vec3(0.012, 0.012, 0.013) + (grain_edge * 0.14 + crest * (0.10 + 0.20 * grain_edge))
		* vec3(1.0, 0.95, 0.87);
	float alpha = max(dark * 0.994, crest * 0.76) * smoothstep(0.0, 0.13, surge);
	// The world disappears outside a narrow, soft opening over the real hero.
	float hero_opening = (1.0 - smoothstep(0.018, 0.076, r)) * smoothstep(0.50, 0.95, surge);
	alpha *= 1.0 - hero_opening * 0.75;

	if (suction > 0.0) {
		float pull = smoothstep(0.0, 0.96, suction);
		float radius = max(0.015, 1.17 - pull * 1.16);
		float d = r / radius;
		float bend = angle + d * (1.1 + pull * 2.8) + pull * 1.57 + 0.16 * sin(angle * 2.0);
		vec2 flow_uv = vec2(cos(bend), sin(bend)) * (d * 0.71 + 0.34);
		float film = mineral(flow_uv * vec2(1.55, 2.31) + vec2(pull * 0.61, -pull * 1.84), 0.24);
		float ribbon_phase = bend * 4.0 + film * 0.81 + sin(angle * 2.0) * 0.62;
		float ribbon = smoothstep(-0.48, 0.97, sin(ribbon_phase));
		float seams = smoothstep(0.52, 0.95, sin(ribbon_phase * 2.0 + d * 8.0));
		float reach = 1.0 - smoothstep(0.48, 0.94, d - ribbon * 0.22);
		float streak = reach * ribbon * smoothstep(0.04, 0.36, film) * smoothstep(0.014, 0.12, d);
		float fold = (1.0 - smoothstep(0.24, 0.75, d + 0.11 * sin(bend * 4.0))) * 0.91;
		float vanish = 1.0 - smoothstep(0.87, 0.99, suction);
		float mix_in = smoothstep(0.0, 0.14, suction);
		vec3 ash = vec3(0.013, 0.013, 0.014) + streak * (0.42 + seams * 0.26) * vec3(1.0, 0.95, 0.86);
		color = mix(color, ash, mix_in);
		alpha = mix(alpha, max(fold, reach * ribbon * (0.42 + 0.58 * streak)) * vanish, mix_in);
	}
	COLOR = vec4(color, clamp(alpha, 0.0, 1.0));
}
