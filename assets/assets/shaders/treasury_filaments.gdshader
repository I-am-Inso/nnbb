shader_type canvas_item;
render_mode unshaded, blend_add;

group_uniforms treasury;
uniform sampler2D magic_atlas : hint_default_black, filter_linear, repeat_disable;
uniform float local_time = 0.0;
uniform float intensity : hint_range(0.0, 2.0) = 0.65;
uniform bool quiet = false;
uniform bool use_fog_mask = false;
uniform sampler2D fog_mask : hint_default_black, filter_linear, repeat_disable;
uniform vec2 fog_grid_size = vec2(1.0);
uniform float fog_phase : hint_range(0.0, 1.0) = 1.0;
uniform vec4 world_rect = vec4(0.0, 0.0, 1.0, 1.0);
group_uniforms;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(2.0, 1.75);
	float angle = atan(p.y, p.x);
	float radius = length(p);
	float t = quiet ? 0.0 : local_time;
	float light = 0.0;
	// Unequal winding strands pass around the door, rather than tracing its silhouette.
	for (int i = 0; i < 3; i++) {
		float seed = float(i) * 2.0944;
		float winding = angle * 3.0 + t * (0.72 + float(i) * 0.17) + seed;
		float path = 0.57 + sin(winding) * 0.105 + sin(angle * 7.0 - t * 0.43 + seed) * 0.025;
		float distance_to_wire = abs(radius - path);
		float broken = smoothstep(-0.6, 0.7, sin(angle * 2.0 - t * 0.45 + seed));
		light += (exp(-distance_to_wire * 210.0) + exp(-distance_to_wire * 44.0) * 0.16) * broken;
	}
	// The painted wreath supplies irregular smoke and microfilaments beneath the live wires.
	vec2 warp = vec2(sin(UV.y * 15.0 + t), cos(UV.x * 13.0 - t * 0.8)) * 0.012;
	vec2 source_uv = clamp(UV + warp, vec2(0.006), vec2(0.994));
	vec4 painting = texture(magic_atlas, source_uv / vec2(4.0, 2.0));
	float painted_light = max(painting.r, max(painting.g, painting.b)) * painting.a;
	light += painted_light * 0.28;
	if (!quiet) {
		for (int i = 0; i < 6; i++) {
			float seed = float(i) * 1.618;
			float age = fract(t * (0.11 + float(i) * 0.009) + seed);
			vec2 mote = vec2(sin(seed * 7.3 + age * 2.0) * 0.66, 0.72 - age * 1.5);
			float d = length(p - mote);
			light += exp(-d * 220.0) * sin(age * 3.14159) * 0.95;
		}
	}
	float feather = 1.0 - smoothstep(0.83, 1.0, max(abs(p.x), abs(p.y)));
	if (use_fog_mask) {
		// Reuse the floor's exact admission mask so strands stop at fog and secret seals.
		vec2 tile_position = (world_rect.xy + UV * world_rect.zw) / 72.0;
		vec2 tile = floor(tile_position);
		vec4 exact = texture(fog_mask, (tile + vec2(0.25)) / fog_grid_size);
		// Live door artwork also uses exact admission: the unknown room's edge must not erase the seal.
		float cover = mix(exact.r, exact.g, fog_phase);
		float bounds = step(0.0, tile.x) * step(0.0, tile.y) * (1.0 - step(fog_grid_size.x, tile.x)) * (1.0 - step(fog_grid_size.y, tile.y));
		feather *= (1.0 - clamp(cover, 0.0, 1.0)) * (1.0 - step(0.75, exact.g)) * bounds;
	}
	vec3 gold = mix(vec3(1.0, 0.38, 0.065), vec3(1.0, 0.88, 0.49), clamp(light, 0.0, 1.0));
	COLOR = vec4(gold, min(light, 1.0) * feather * intensity) * COLOR;
}
