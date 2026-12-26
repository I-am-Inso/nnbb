shader_type canvas_item;
render_mode unshaded, blend_mix;

// The impact's pressure front: one refracting ring crosses the air from the hero's feet, splitting light
// at its edge like a lens. Light and shadow themselves come from the dungeon's own lights.
// Covers the whole viewport; hide the node while the ring is not travelling.
uniform sampler2D screen_texture : hint_screen_texture, filter_linear;

group_uniforms animation;
uniform float wave_progress : hint_range(0.0, 1.0) = 0.0;
uniform float wave_strength : hint_range(0.0, 1.0) = 0.0;
uniform bool reduced_flashes = false;
group_uniforms shape;
uniform vec2 wave_center_uv = vec2(0.5, 0.45);
uniform float floor_squash = 1.0;
uniform float viewport_aspect = 0.5625;
// The front stays on the map: it stops above the run HUD and below the run header.
uniform float hud_top_uv = 1.0;
uniform float header_uv = 0.0;
group_uniforms;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 aspect = vec2(viewport_aspect, 1.0);
	vec2 d = (uv - wave_center_uv) * aspect;
	float r = length(vec2(d.x, d.y / floor_squash));
	float travel = 1.0 - pow(1.0 - wave_progress, 2.4);
	float radius = mix(0.02, 0.95, travel);
	float width = mix(0.018, 0.06, travel);
	float band = exp(-pow((r - radius) / width, 2.0)) * wave_strength * (1.0 - travel);
	band *= (1.0 - smoothstep(hud_top_uv - 0.04, hud_top_uv, uv.y)) * smoothstep(header_uv, header_uv + 0.04, uv.y);
	vec2 dir = (r > 0.0001 ? d / r : vec2(0.0)) / aspect;
	vec2 offset = dir * band * (reduced_flashes ? 0.0 : 0.015);
	vec2 fringe = dir * band * (reduced_flashes ? 0.0 : 0.004);
	COLOR = vec4(texture(screen_texture, uv - offset - fringe).r,
		texture(screen_texture, uv - offset).g,
		texture(screen_texture, uv - offset + fringe).b, 1.0);
}
