// Same continuous terrain field for the floor and its world-space mechanisms.
vec4 sample_dungeon_fog(sampler2D mask, vec2 uv, vec2 grid) {
	vec2 radius = vec2(0.65) / grid;
	vec4 feather = texture(mask, uv) * 0.25;
	feather += (texture(mask, uv + vec2(radius.x, 0.0)) + texture(mask, uv - vec2(radius.x, 0.0))
		+ texture(mask, uv + vec2(0.0, radius.y)) + texture(mask, uv - vec2(0.0, radius.y))) * 0.125;
	feather += (texture(mask, uv + radius) + texture(mask, uv - radius)
		+ texture(mask, uv + vec2(radius.x, -radius.y)) + texture(mask, uv + vec2(-radius.x, radius.y))) * 0.0625;
	return feather;
}
