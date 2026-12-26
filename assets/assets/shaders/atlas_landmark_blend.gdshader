shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform vec4 frame_region = vec4(0.0, 0.0, 0.5, 0.5);
uniform vec2 next_frame_offset = vec2(0.5, 0.0);
uniform float frame_blend : hint_range(0.0, 1.0) = 0.0;
// The animated host rides its own plane of the panorama under it: the sprite's place in map pixels and
// sheet UV per world pixel let it take the same parting as the painting it covers.
#include "res://assets/shaders/atlas_depth_view.gdshaderinc"
uniform vec2 sprite_origin = vec2(0.0);
uniform vec2 sprite_scale = vec2(1.0);
uniform float uv_per_world = 0.0;

varying vec2 map_px;

void vertex() {
	map_px = sprite_origin + VERTEX * sprite_scale;
}

void fragment() {
	vec2 inset = TEXTURE_PIXEL_SIZE * 0.5;
	float world_y = map_px.y / view_scale;
	float shift = atlas_world_x(map_px.x, world_y).x - (view_center + (map_px.x - view_half) / view_scale);
	vec2 uv = clamp(UV + vec2(shift * uv_per_world, 0.0), frame_region.xy + inset, frame_region.xy + frame_region.zw - inset);
	vec4 current = texture(TEXTURE, uv);
	vec4 following = texture(TEXTURE, uv + next_frame_offset);
	// Blend coverage with color to preserve transparent painted edges.
	COLOR = mix(vec4(current.rgb * current.a, current.a), vec4(following.rgb * following.a, following.a), frame_blend);
}
