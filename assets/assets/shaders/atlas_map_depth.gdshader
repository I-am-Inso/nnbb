shader_type canvas_item;
render_mode unshaded;

// The Atlas of Scars panorama in one pass: the painting parted into its planes, air in front of the far
// gap, and dust hanging at two distances. Two painted tiles are bound at a time; the view never
// spans more than two (AtlasOfScarsMap keeps them in step with the camera).
#include "res://assets/shaders/atlas_depth_view.gdshaderinc"

uniform vec2 view_size = vec2(720.0, 1280.0);
uniform sampler2D tile_a : filter_linear, repeat_disable;
uniform sampler2D tile_b : filter_linear, repeat_disable;
// World rect of each bound tile (x, y, w, h) and where it starts inside its texture (gutter).
uniform vec4 tile_a_rect = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 tile_b_rect = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec2 tile_a_origin = vec2(4.0);
uniform vec2 tile_b_origin = vec2(4.0);
uniform vec3 backing : source_color = vec3(0.015, 0.02, 0.025);
// Far air: the back gap pales toward a cool cave haze; the nearest slope sinks a little into shadow.
uniform vec3 haze_color : source_color = vec3(0.34, 0.40, 0.48);
uniform float far_haze : hint_range(0.0, 1.0) = 0.0;
uniform float near_shade : hint_range(0.0, 1.0) = 0.0;
// Dust in the air, 0 switches it off (reduced motion).
uniform float dust : hint_range(0.0, 1.0) = 0.0;
uniform vec3 dust_color : source_color = vec3(1.0, 0.86, 0.62);

vec3 hash3(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

vec4 tile_sample(vec2 world) {
	if (tile_a_rect.z > 0.0 && world.x >= tile_a_rect.x && world.x < tile_a_rect.x + tile_a_rect.z) {
		return texture(tile_a, (tile_a_origin + world - tile_a_rect.xy) / vec2(textureSize(tile_a, 0)));
	}
	if (tile_b_rect.z > 0.0 && world.x >= tile_b_rect.x && world.x < tile_b_rect.x + tile_b_rect.z) {
		return texture(tile_b, (tile_b_origin + world - tile_b_rect.xy) / vec2(textureSize(tile_b, 0)));
	}
	return vec4(backing, 1.0);
}

// Soft specks on a world grid at one distance; cell is in world pixels.
float dust_layer(vec2 view, float d, float cell, float radius, float drift, float seed) {
	float wy = view.y / view_scale;
	vec2 world = vec2(atlas_plane_x(view.x, d), wy) + vec2(TIME * drift * 0.6, -TIME * drift);
	vec2 id = floor(world / cell);
	vec3 h = hash3(id + seed);
	if (h.z > 0.45) {
		return 0.0;
	}
	vec2 centre = (id + 0.15 + h.xy * 0.7) * cell;
	centre.x += sin(TIME * 0.4 + h.y * 6.28) * cell * 0.12;
	float r = radius * (0.6 + 0.4 * h.x);
	float speck = 1.0 - smoothstep(r * 0.35, r, length(world - centre));
	return speck * (0.45 + 0.55 * sin(TIME * (0.5 + h.y) + h.x * 6.28) * 0.5 + 0.275);
}

void fragment() {
	vec2 view = UV * view_size;
	float wy = view.y / view_scale;
	vec2 at = atlas_world_x(view.x, wy);
	vec3 rgb = tile_sample(vec2(at.x, wy)).rgb;
	float d = at.y;
	float lum = max(max(rgb.r, rgb.g), rgb.b);
	rgb = mix(rgb, haze_color * (0.45 + 0.55 * lum), far_haze * smoothstep(0.55, 1.0, d));
	rgb *= 1.0 - near_shade * (1.0 - smoothstep(0.0, 0.3, d));
	if (dust > 0.0) {
		// Two distances are enough to read as depth; each layer is a full-screen hash per pixel.
		float far_dust = dust_layer(view, 0.75, 110.0, 6.0, 7.0, 0.0) * 0.45;
		float near_dust = dust_layer(view, -0.35, 320.0, 16.0, 14.0, 41.0) * 0.6;
		rgb += dust_color * (far_dust + near_dust) * dust * 0.5;
	}
	COLOR = vec4(rgb, 1.0);
}
