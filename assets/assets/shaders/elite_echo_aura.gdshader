shader_type canvas_item;
render_mode unshaded;

uniform sampler2D film : filter_linear, repeat_enable;
uniform bool has_film = false;
uniform bool still = false;
uniform float seed = 0.0;
uniform float collapse : hint_range(0.0, 1.0) = 0.0;
uniform bool live_contour = false;
// 1.0 paints the elite contour; above it a wider crimson halo (Atlas guardians).
uniform float contour_reach = 1.0;
uniform bool has_body = false;
uniform sampler2D body_tex : filter_linear, repeat_disable;
uniform vec4 body_crop = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 body_projection = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 body_pixel = vec2(0.01);

float body_alpha(vec2 p) {
	vec2 inside = step(vec2(0.0), p) * step(p, vec2(1.0));
	return texture(body_tex, body_crop.xy + clamp(p, vec2(0.0), vec2(1.0)) * body_crop.zw).a * inside.x * inside.y;
}

vec4 rising_aura(vec2 uv, float t) {
	float flow = uv.y * 5.6 + t * 1.84;
	float sway = sin(flow + uv.x * 5.2) * 0.029 + sin(flow * 2.3 - uv.x * 9.0) * 0.013;
	float surge = 0.82 + sin(t * 2.5 + uv.x * 9.5 + uv.y * 2.6) * 0.18;
	float mask = 0.0;
	if (has_body) {
		vec2 p = body_projection.xy + uv * body_projection.zw;
		float tip = smoothstep(0.76, 0.99, sin(t * 1.8 + uv.x * 13.0));
		float up = (8.0 + tip * 5.0) * body_pixel.y;
		float h = (5.8 + surge * 1.9) * body_pixel.x;
		float skin = body_alpha(p);
		if (contour_reach > 1.0) {
			// Averaged rings fade outwards; a single wide offset would read as a flat copy of the body.
			float halo = 0.0;
			for (int ring = 1; ring <= 3; ring++) {
				vec2 o = vec2(h, up) * contour_reach * float(ring) / 3.0;
				halo += (body_alpha(p + vec2(-o.x, 0.0)) + body_alpha(p + vec2(o.x, 0.0)) + body_alpha(p + vec2(0.0, o.y))
					+ body_alpha(p + vec2(-o.x, o.y) * 0.7) + body_alpha(p + vec2(o.x, o.y) * 0.7) + body_alpha(p - vec2(0.0, o.y * 0.35))) / 18.0;
			}
			mask = smoothstep(0.02, 0.45, halo) * (1.0 - smoothstep(0.13, 0.75, skin));
		} else {
			float edge = max(body_alpha(p + vec2(-h, 0.0)), body_alpha(p + vec2(h, 0.0)));
			edge = max(edge, body_alpha(p + vec2(0.0, up)));
			edge = max(edge, body_alpha(p - vec2(0.0, 4.5 * body_pixel.y)));
			edge = max(edge, body_alpha(p + vec2(-h * 0.74, up * 0.67)));
			edge = max(edge, body_alpha(p + vec2(h * 0.74, up * 0.67)));
			mask = smoothstep(0.08, 0.86, edge) * (1.0 - smoothstep(0.13, 0.75, skin));
		}
	} else {
		float shape = length((uv - vec2(0.5, 0.55)) * vec2(2.12, 2.22));
		mask = smoothstep(0.61, 0.83, shape) * (1.0 - smoothstep(0.88, 0.99, shape));
	}
	float phase = (uv.x + sway) * 68.0 + uv.y * 8.7 + t * 2.0;
	float wire = smoothstep(0.73, 0.98, sin(phase)) * smoothstep(-0.28, 0.82, sin(flow * 2.3 + uv.x * 16.0));
	vec4 scrap = texture(film, vec2((uv.x + sway) * 2.13 + seed * 0.11, uv.y * 1.18 + t * 0.28));
	float film_shape = has_film ? scrap.a : 0.0;
	float torn_edge = film_shape * smoothstep(0.13, 0.45, scrap.r);
	float ash = clamp(wire * 0.93 + torn_edge * 0.79, 0.0, 1.0);
	float alpha = max(wire * 0.85, film_shape * 0.92);
	if (contour_reach > 1.0) {
		float tongue = 0.5 + 0.5 * sin(flow * 2.3 + (uv.x + sway) * 34.0);
		// Crimson and bone ash, away from the orange of ignite.
		vec3 scar = mix(vec3(0.16, 0.01, 0.03), vec3(0.66, 0.02, 0.07), mask * mask * (0.45 + tongue * 0.55));
		return vec4(mix(scar, vec3(0.86, 0.72, 0.64), ash * mask * 0.8), mask * surge * max(alpha * 0.85, 0.36 + tongue * 0.5));
	}
	vec3 ink = mix(vec3(0.032, 0.029, 0.026), vec3(0.63, 0.59, 0.54), ash);
	return vec4(ink, mask * surge * alpha);
}

vec4 collapsing_aura(vec2 uv, float t) {
	vec2 p = (uv - vec2(0.5, 0.52)) * vec2(2.0, 1.84);
	float core_r = length(p);
	float pull = smoothstep(0.05, 0.95, collapse);
	p /= max(0.08, 1.0 - pull * 0.93);
	float r = length(p);
	float a = atan(p.y, p.x + 0.00001);
	float twist = a + r * (0.67 + pull * 2.4) + t * 0.41 + pull * 4.7;
	float lobe = sin(a * 2.0 - seed + t * 0.66 + r * 2.7) * 0.13
		+ sin(a * 5.0 + seed + t * 0.91) * 0.062;
	float pulse = 0.77 + 0.23 * sin(t * 2.45 + a * 1.7 + seed);
	float reach = (1.0 - smoothstep(0.79, 1.19, r + lobe)) * smoothstep(0.24, 0.47, r - lobe);
	float wire_phase = twist * 4.0 + r * 15.0 + 0.52 * sin(a * 3.0);
	float wire_breaks = smoothstep(-0.30, 0.70, sin(a * 2.0 - r * 6.4 + t * 1.7 + seed));
	float wire = smoothstep(0.75, 0.99, sin(wire_phase)) * wire_breaks;
	float wake = smoothstep(0.21, 0.97, sin(wire_phase - 0.43)) * wire_breaks * 0.45;
	vec2 film_uv = vec2(0.5) + vec2(cos(twist), sin(twist)) * r * 0.54;
	film_uv += vec2(sin(t * 0.88), cos(t * 0.71)) * 0.095;
	vec4 painted = texture(film, film_uv);
	float film_shape = has_film ? painted.a : 0.0;
	float film_edge = film_shape * smoothstep(0.10, 0.47, painted.r);
	float tear = smoothstep(-0.45, 0.82, sin(a * 2.0 + seed * 0.64 + t * 0.62));
	float ash = clamp(max(wire * 0.91, wake) + film_edge * (0.60 + tear * 0.40), 0.0, 1.0);
	float matte = reach * pulse * max(film_shape * (0.69 + 0.31 * tear), max(wire * 0.86, wake));
	vec3 ink = mix(vec3(0.028, 0.026, 0.025), vec3(0.66, 0.63, 0.58), ash);

	// The cloth curls first; a dark pinched aperture forms against the converging wakes.
	float mouth = smoothstep(0.08, 0.36, collapse) * (1.0 - smoothstep(0.79, 1.0, collapse));
	float aperture = (0.16 + 0.11 * sin(collapse * 3.14159)) * (1.0 - pull * 0.81);
	float uneven_edge = core_r + sin(a * 3.0 + pull * 6.0) * aperture * 0.14;
	float core = (1.0 - smoothstep(aperture * 0.72, aperture * 1.15, uneven_edge)) * mouth;
	float rim = (1.0 - smoothstep(aperture * 0.10, aperture * 0.31, abs(uneven_edge - aperture)))
		* smoothstep(-0.28, 0.95, sin(a * 3.0 + pull * 8.0 + seed)) * mouth;
	vec3 color = mix(ink, vec3(0.012, 0.010, 0.009), core);
	color = mix(color, vec3(0.62, 0.56, 0.48), rim);
	return vec4(color, max(matte, max(core, rim)) * (1.0 - smoothstep(0.90, 1.0, collapse)));
}

void fragment() {
	float t = still ? seed : TIME + seed;
	if (live_contour) {
		COLOR = rising_aura(UV, t);
	} else {
		COLOR = collapsing_aura(UV, t);
	}
}
