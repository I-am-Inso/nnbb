shader_type canvas_item;
render_mode unshaded, blend_add;

uniform sampler2D magic_atlas : hint_default_black, filter_linear, repeat_disable;
uniform float tile_index = 0.0;
uniform float local_time = 0.0;
uniform float intensity = 1.0;
uniform bool quiet = false;
uniform bool ambient = false;
uniform sampler2D fog_mask : hint_default_black, filter_linear, repeat_disable;
uniform vec2 fog_grid_size = vec2(1.0);
uniform float fog_phase = 1.0;
uniform vec2 world_center = vec2(0.0);
uniform vec2 world_extent = vec2(1.0);
uniform float world_rotation = 0.0;
uniform vec2 mouth_tile = vec2(-1.0);

void fragment() {
	float t = quiet ? 0.0 : local_time;
	vec2 p = UV - vec2(0.5);
	vec2 warp = vec2(sin(p.y * 19.0 + t * 1.3), sin(p.x * 15.0 - t * 0.9)) * 0.012;
	vec2 sample_uv = clamp(UV + warp, vec2(0.005), vec2(0.995));
	vec2 cell = vec2(mod(tile_index, 4.0), floor(tile_index / 4.0));
	vec4 painted = texture(magic_atlas, (cell + sample_uv) / vec2(4.0, 2.0));
	float light = max(painted.r, max(painted.g, painted.b));
	float coverage = smoothstep(0.03, 0.25, light) * painted.a;
	vec3 rgb = painted.rgb;
	if (ambient) {
		// Unequal star arms wander along the masonry rather than describing a ring.
		float strands = 0.0;
		for (int i = 0; i < 4; i++) {
			float seed = float(i) * 1.731;
			float turn = seed + 0.16 * sin(t * 0.37 + seed);
			vec2 q = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * p;
			float wire = q.y - sin(q.x * 13.0 + t * (0.6 + float(i) * 0.13) + seed) * 0.024;
			float envelope = exp(-abs(q.x) * (5.0 + float(i))) * smoothstep(-0.8, 0.7, sin(q.x * 11.0 - t * 0.7 + seed));
			strands += (exp(-abs(wire) * 260.0) + exp(-abs(wire) * 54.0) * 0.10) * envelope;
		}
		float nexus = exp(-length(p) * 135.0) * 1.6;
		float pin_rays = exp(-abs(p.x) * 260.0 - abs(p.y) * 14.0) + exp(-abs(p.y) * 260.0 - abs(p.x) * 21.0);
		coverage = coverage * 0.5 + strands * 1.1 + nexus + pin_rays * 0.85;
		rgb = mix(vec3(0.86, 0.39, 0.08), vec3(1.0, 0.92, 0.67), clamp(coverage, 0.0, 1.0));
	}
	vec2 edges = min(UV, vec2(1.0) - UV);
	float feather = smoothstep(0.0, 0.07, min(edges.x, edges.y));
	vec2 local = p * world_extent;
	vec2 world = world_center + mat2(vec2(cos(world_rotation), sin(world_rotation)), vec2(-sin(world_rotation), cos(world_rotation))) * local;
	vec2 tile = floor(world / 72.0);
	vec4 exact = texture(fog_mask, (tile + vec2(0.25)) / fog_grid_size);
	float admission = (1.0 - mix(exact.r, exact.g, fog_phase)) * (1.0 - step(0.75, exact.g));
	// The seal is temporarily protected as hard fog while its public masonry charges.
	if (distance(tile, mouth_tile) < 0.1) { admission = 1.0; }
	float bounds = step(0.0, tile.x) * step(0.0, tile.y) * (1.0 - step(fog_grid_size.x, tile.x)) * (1.0 - step(fog_grid_size.y, tile.y));
	feather *= clamp(admission, 0.0, 1.0) * bounds;
	COLOR = vec4(rgb, min(coverage, 1.0) * feather * intensity) * COLOR;
}
