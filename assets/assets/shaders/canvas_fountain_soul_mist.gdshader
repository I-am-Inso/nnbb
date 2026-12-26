shader_type canvas_item;
render_mode unshaded, blend_add;

group_uniforms soul_mist;
uniform sampler2D energy_texture : source_color, hint_default_black, filter_linear, repeat_disable;
uniform bool use_energy_texture = false;
uniform bool quiet = false;
uniform float local_time = 0.0;
uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform float absorption : hint_range(0.0, 1.0) = 0.0;
uniform float intensity : hint_range(0.0, 2.0) = 1.0;
uniform vec4 clip_bounds = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 viewport_size = vec2(720.0, 1280.0);
uniform vec2 hero_center = vec2(0.5);
uniform vec2 hero_radii = vec2(0.0556, 0.0406);
group_uniforms;

float cloud(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(cell, vec2(127.1, 311.7)), dot(cell + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(cell + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(cell + vec2(1.0), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	float t = quiet ? 0.0 : local_time;
	vec2 p = (UV - vec2(0.5)) * vec2(2.0, 2.15);
	float low = cloud(p * 3.5 + vec2(t * 0.12, -t * 0.19));
	float grain = cloud(p * 11.0 + low * 2.4 - vec2(t * 0.21, t * 0.09));
	float density = low * 0.65 + grain * 0.35;
	float radius = length(p + vec2((low - 0.5) * 0.24, (grain - 0.5) * 0.18));
	float feather = 1.0 - smoothstep(0.42, 0.97, radius);
	float veins = exp(-abs(grain - 0.51 + (low - 0.5) * 0.38) * 63.0);
	float mist = smoothstep(0.32, 0.83, density) * feather;
	float pulse = quiet ? 0.85 : 0.82 + sin(t * 2.6) * 0.10 + sin(t * 1.17 + 0.6) * 0.05;
	vec3 rgb = mix(vec3(0.025, 0.16, 0.15), vec3(0.22, 0.55, 0.43), density);
	float light = mist * 0.21 + veins * feather * 0.045;
	if (use_energy_texture) {
		// Preserve the painting's uneven smoke and filigree rather than tinting a flat disc.
		vec2 warp = vec2(low - 0.5, grain - 0.5) * (quiet ? 0.0 : 0.035);
		vec4 paint = texture(energy_texture, clamp(UV + warp, vec2(0.003), vec2(0.997)));
		float luminance = max(paint.r, max(paint.g, paint.b));
		// Reject the plate's broad neutral haze; retain cyan veins and narrow bright cores.
		float chroma = max(paint.g, paint.b) - paint.r;
		float structure = length(vec2(dFdx(luminance), dFdy(luminance)));
		float colored = smoothstep(0.025, 0.15, chroma);
		float core = smoothstep(0.018, 0.09, structure) * smoothstep(0.70, 0.96, luminance);
		float detail = clamp(colored + core * 0.85, 0.0, 1.0);
		float matte = smoothstep(0.035, 0.24, luminance) * paint.a * feather * detail;
		matte *= 1.0 - smoothstep(0.0, 0.28, absorption);
		rgb = mix(rgb, paint.rgb * vec3(0.68, 1.0, 0.91), matte * 0.85);
		light += matte * (0.30 + charge * 0.26);
	}
	// A tight elliptical shimmer remains physically fixed to the pool under the expanding strands.
	vec2 basin_uv = (UV - vec2(0.5, 0.82)) * vec2(2.0, 5.0);
	float basin = exp(-length(basin_uv) * 19.0);
	rgb += vec3(0.08, 0.50, 0.35) * basin;
	light += basin * (0.35 + charge * 0.50);
	vec2 edge = min(SCREEN_UV - clip_bounds.xy, clip_bounds.zw - SCREEN_UV) * viewport_size;
	float map_clip = smoothstep(0.0, 5.0, min(edge.x, edge.y));
	float hero_distance = length((SCREEN_UV - hero_center) / hero_radii);
	float hero_gap = mix(0.06, 1.0, smoothstep(0.65, 1.45, hero_distance));
	hero_gap = mix(hero_gap, 1.0, smoothstep(0.0, 0.8, absorption));
	COLOR = vec4(rgb, light * intensity * pulse * map_clip * hero_gap) * COLOR;
}
