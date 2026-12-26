shader_type canvas_item;

// One texel per tile plus an empty border (see DungeonFloorView.get_minimap_snapshot):
// R mapped floor, G mapped wall, B current sight, A seen (1.0) or sketched (~0.43). Linear filtering turns the cell grid
// into rounded ink contours; the 0.5 iso-line is the wall edge.
uniform sampler2D map_tex : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D prev_tex : hint_default_black, filter_linear, repeat_disable;
uniform vec2 tex_size = vec2(1.0);
uniform vec2 surface_px = vec2(200.0);
uniform vec2 view_origin = vec2(0.0);
uniform float px_per_tile = 10.0;
uniform float reveal : hint_range(0.0, 1.0) = 1.0;
uniform vec2 hero_pos = vec2(-1000.0);
uniform vec2 stairs_pos = vec2(-1000.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 px = UV * surface_px;
	vec2 g = view_origin + px / px_per_tile;
	vec2 tuv = (g + 1.0) / tex_size;
	vec4 cur = texture(map_tex, tuv);
	vec4 prev = texture(prev_tex, tuv);

	// New cells spread in as an ink front; the front's leading edge smoulders briefly.
	float grow = 1.0;
	float ember = 0.0;
	if (reveal < 1.0) {
		float n = value_noise(g * 1.6) * 0.65 + value_noise(g * 4.1) * 0.35;
		float front = reveal * 1.3 - 0.15;
		grow = smoothstep(front + 0.07, front - 0.07, n);
		float gained = clamp(cur.r - prev.r, 0.0, 1.0);
		ember = gained * (1.0 - smoothstep(0.0, 0.11, abs(n - front))) * (1.0 - reveal);
	}
	float floor_f = mix(prev.r, cur.r, grow);
	float wall_f = mix(prev.g, cur.g, grow);
	float sight = mix(prev.b, cur.b, smoothstep(0.0, 1.0, reveal));
	// Sketched-only cells (room interiors and exit stubs not yet in sight) stay faint.
	float seen = smoothstep(0.6, 0.92, mix(prev.a, cur.a, grow) / max(max(floor_f, wall_f), 0.001));

	// Smoked glass with a darker rim so the bronze frame reads as depth.
	vec2 c = UV - 0.5;
	float rim = smoothstep(0.30, 0.52, max(abs(c.x), abs(c.y)));
	vec3 col = vec3(0.022, 0.025, 0.030) + (hash(floor(px)) - 0.5) * 0.012;
	float alpha = mix(0.24, 0.52, rim);

	float fw = max(fwidth(floor_f), 0.0001);
	float fill = smoothstep(0.5 - fw, 0.5 + fw, floor_f);
	float paper = 0.86 + 0.14 * value_noise(px * 0.32);
	vec3 explored = vec3(0.33, 0.285, 0.22) * paper;
	vec3 lit = vec3(0.80, 0.665, 0.45) * paper;
	vec3 floor_col = mix(explored, lit, clamp(sight * 1.15, 0.0, 1.0)) * mix(0.62, 1.0, seen);
	col = mix(col, floor_col, fill * mix(0.5, 0.8, seen));
	alpha = mix(alpha, mix(0.5, 0.78, seen), fill);

	// Cartographer's hatching on seen masonry outside the floor.
	float stripe = 1.0 - smoothstep(0.12, 0.26, abs(fract((px.x - px.y) / 4.6) - 0.5));
	float hatch = stripe * smoothstep(0.06, 0.32, wall_f) * (1.0 - fill);
	col = mix(col, vec3(0.58, 0.46, 0.30), hatch * 0.6);
	alpha = max(alpha, hatch * 0.6 * mix(0.5, 1.0, seen));

	float edge_dist = abs(floor_f - 0.5) / fw;
	float edge = (1.0 - smoothstep(0.55, 1.55, edge_dist)) * step(0.02, floor_f);
	vec3 edge_col = mix(vec3(0.62, 0.48, 0.30), vec3(0.95, 0.78, 0.50), sight);
	float edge_gain = edge * mix(0.55, 0.92, seen);
	col = mix(col, edge_col, edge_gain);
	alpha = max(alpha, edge_gain);

	ember *= fill;
	col += vec3(1.0, 0.55, 0.18) * ember * 1.4;
	alpha = max(alpha, ember);

	// Exit: pale diamond around a downward chevron, gently breathing.
	vec2 sp = (g - stairs_pos) * px_per_tile;
	float diamond = abs(sp.x) + abs(sp.y);
	float ring = 1.0 - smoothstep(0.55, 1.35, abs(diamond - 6.0));
	float chevron_w = 2.8 * (2.8 - sp.y) / 4.8;
	float chevron = smoothstep(-2.4, -1.7, sp.y) * (1.0 - smoothstep(chevron_w - 0.6, chevron_w + 0.2, abs(sp.x)));
	float exit_glow = exp(-diamond * diamond / 70.0) * 0.35;
	float breathe = 0.78 + 0.22 * sin(TIME * 2.4);
	vec3 exit_col = vec3(0.70, 0.90, 0.98);
	col = mix(col + exit_col * exit_glow * breathe, exit_col, max(ring, chevron) * breathe);
	alpha = max(alpha, max(max(ring, chevron) * breathe, exit_glow));

	// Hero: ember core, warm halo and a slow sonar ring.
	float hd = length(g - hero_pos) * px_per_tile;
	float halo = exp(-hd * hd / 60.0) * 0.6;
	float core = 1.0 - smoothstep(2.6, 3.7, hd);
	float t = fract(TIME * 0.55);
	float pulse = (1.0 - smoothstep(0.0, 1.5, abs(hd - (4.0 + t * 15.0)))) * (1.0 - t) * 0.75;
	col += vec3(1.0, 0.72, 0.36) * (halo + pulse);
	col = mix(col, vec3(1.0, 0.95, 0.80), core);
	alpha = max(alpha, max(core, halo + pulse));

	COLOR = vec4(col, alpha * COLOR.a);
}
