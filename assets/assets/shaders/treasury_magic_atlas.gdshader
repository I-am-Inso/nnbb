shader_type canvas_item;
render_mode unshaded, blend_add;

uniform sampler2D magic_atlas : hint_default_black, filter_linear, repeat_disable;
uniform float tile_index : hint_range(0.0, 7.0) = 0.0;
uniform float local_time = 0.0;
uniform float intensity : hint_range(0.0, 3.0) = 1.0;
uniform float distortion : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float radius = length(p);
	// A vortex twists continuously; atlas cells are independent primitives, never animation frames.
	float turn = distortion * (1.0 - smoothstep(0.0, 0.7, radius)) * sin(local_time * 1.8 + radius * 8.0);
	float c = cos(turn);
	float s = sin(turn);
	vec2 warped = mat2(vec2(c, -s), vec2(s, c)) * p + vec2(0.5);
	vec2 cell = vec2(mod(tile_index, 4.0), floor(tile_index / 4.0));
	vec2 atlas_uv = (cell + clamp(warped, vec2(0.004), vec2(0.996))) / vec2(4.0, 2.0);
	vec4 painted = texture(magic_atlas, atlas_uv);
	// Luminance matte also supports a black-backed source without a rectangular additive haze.
	float luminance = max(painted.r, max(painted.g, painted.b));
	float coverage = smoothstep(0.035, 0.24, luminance) * painted.a;
	vec2 edge = min(UV, vec2(1.0) - UV);
	float feather = smoothstep(0.0, 0.055, min(edge.x, edge.y));
	COLOR = vec4(painted.rgb, coverage * feather * intensity) * COLOR;
}
