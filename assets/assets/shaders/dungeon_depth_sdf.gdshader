shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Signed distance to the wall outline in cells, rendered once per layout into
// DungeonDepthPass's SubViewport. cells_tex holds one texel per cell (wall = 1).
// Positive inside walls (chessboard distance, so wall-top offsets stay square
// like masonry), negative on the floor (Euclidean, so occlusion stays round).
// Encoded as 0.5 + d / (2 * sdf_range); cells outside the grid count as wall.
// A cut wall cell (cut_tex, dungeon_depth_shape.gdshaderinc) is wall only on
// the wall side of its chamfer or arc.

#include "res://assets/shaders/dungeon_depth_shape.gdshaderinc"

uniform sampler2D cells_tex : filter_nearest, repeat_disable;
uniform sampler2D cut_tex : filter_nearest, repeat_disable;
uniform bool use_cuts = false;
uniform vec2 grid_size = vec2(21.0, 35.0);
uniform float sdf_range = 1.5;

bool is_wall(vec2 cell) {
	if (any(lessThan(cell, vec2(0.0))) || any(greaterThanEqual(cell, grid_size))) {
		return true;
	}
	return texture(cells_tex, (cell + 0.5) / grid_size).r > 0.5;
}

void fragment() {
	vec2 p = UV * grid_size;
	vec2 home = floor(p);
	ivec4 home_cut = use_cuts ? shape_at(cut_tex, home) : ivec4(0);
	bool inside = home_cut.r != 0 ? shape_side(home_cut, p, home) > 0.0 : is_wall(home);
	float best = sdf_range;
	for (int dy = -2; dy <= 2; dy++) {
		for (int dx = -2; dx <= 2; dx++) {
			vec2 cell = home + vec2(float(dx), float(dy));
			vec2 gap = max(abs(p - cell - 0.5) - 0.5, vec2(0.0));
			float box = inside ? max(gap.x, gap.y) : length(gap);
			ivec4 cut = use_cuts ? shape_at(cut_tex, cell) : ivec4(0);
			if (cut.r != 0) {
				// The part of the cell across the outline from p's side.
				float side = shape_side(cut, p, cell);
				best = min(best, max(box, max(inside ? side : -side, 0.0)));
			} else if (is_wall(cell) != inside) {
				best = min(best, box);
			}
		}
	}
	float d = inside ? best : -best;
	COLOR = vec4(vec3(clamp(0.5 + d / (2.0 * sdf_range), 0.0, 1.0)), 1.0);
}
