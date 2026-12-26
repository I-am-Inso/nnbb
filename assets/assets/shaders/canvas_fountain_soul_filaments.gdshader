shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float local_time = 0.0;
uniform bool quiet = false;
uniform vec4 clip_bounds = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 viewport_size = vec2(720.0, 1280.0);
uniform vec2 hero_center = vec2(0.5);
uniform vec2 hero_radii = vec2(0.0556, 0.0406);
uniform float absorption : hint_range(0.0, 1.0) = 0.0;

varying vec4 filament_tint;
void vertex() {
	filament_tint = COLOR;
}

void fragment() {
	float t = quiet ? 0.0 : local_time;
	// Screen-space irregularities keep a fine broken, painted core on the moving geometry.
	vec2 p = FRAGCOORD.xy;
	float fiber = 0.75 + 0.15 * sin(p.x * 0.49 + sin(p.y * 0.19) * 2.0 - t * 0.7);
	fiber += 0.10 * sin(p.y * 1.31 + p.x * 0.37);
	// SCREEN_UV stays normalized across native window sizes; clipping includes the glow skirts.
	vec2 edge = min(SCREEN_UV - clip_bounds.xy, clip_bounds.zw - SCREEN_UV) * viewport_size;
	float map_clip = smoothstep(0.0, 5.0, min(edge.x, edge.y));
	float hero_distance = length((SCREEN_UV - hero_center) / hero_radii);
	float hero_gap = mix(0.06, 1.0, smoothstep(0.65, 1.45, hero_distance));
	hero_gap = mix(hero_gap, 1.0, smoothstep(0.0, 0.8, absorption));
	COLOR = vec4(filament_tint.rgb, filament_tint.a * fiber * map_clip * hero_gap);
}
