shader_type canvas_item;
render_mode unshaded, blend_mix;

group_uniforms lore_tablet;
uniform float local_time = 0.0;
uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform bool quiet = false;
uniform vec4 seam_color : source_color = vec4(0.88, 0.81, 0.58, 1.0);
group_uniforms;
group_uniforms fog_admission;
uniform bool use_fog_mask = false;
uniform sampler2D fog_mask : hint_default_black, filter_linear, repeat_disable;
uniform vec2 fog_grid_size = vec2(1.0);
uniform float fog_phase : hint_range(0.0, 1.0) = 1.0;
uniform vec4 world_rect = vec4(0.0, 0.0, 1.0, 1.0);
group_uniforms;
varying vec4 vertex_tint;

void vertex() {
	vertex_tint = COLOR;
}

void fragment() {
	vec4 stone = texture(TEXTURE, UV);
	float t = quiet ? 0.0 : local_time;
	float pulse = quiet ? 0.5 : 0.5 + 0.5 * sin(t * (1.2 + charge * 2.2));
	float seams = 0.0;
	// Small irregular seams illuminate the worn painting without replacing its surface.
	for (int i = 0; i < 3; i++) {
		float seed = float(i) * 1.73;
		float path = 0.24 + float(i) * 0.25 + sin(UV.y * 14.0 + seed) * 0.025 + sin(UV.y * 31.0 + seed) * 0.008;
		float wire = abs(UV.x - path);
		float broken = smoothstep(-0.4, 0.65, sin(UV.y * 18.0 + seed));
		float seam_width = max(fwidth(UV.x) * 0.85, 0.0032);
		seams += (1.0 - smoothstep(0.0, seam_width, wire)) * broken;
	}
	float inset = smoothstep(0.03, 0.15, UV.y) * (1.0 - smoothstep(0.84, 0.98, UV.y));
	float light = seams * inset * (0.05 + charge * 0.55) * (0.85 + pulse * 0.15);
	vec3 surface = stone.rgb * (0.90 - charge * 0.12);
	surface += seam_color.rgb * light;
	if (use_fog_mask) {
		vec2 tile = floor((world_rect.xy + UV * world_rect.zw) / 72.0);
		vec4 exact = texture(fog_mask, (tile + vec2(0.25)) / fog_grid_size);
		float admission = (1.0 - clamp(mix(exact.r, exact.g, fog_phase), 0.0, 1.0)) * (1.0 - step(0.75, exact.g));
		float bounds = step(0.0, tile.x) * step(0.0, tile.y) * (1.0 - step(fog_grid_size.x, tile.x)) * (1.0 - step(fog_grid_size.y, tile.y));
		stone.a *= admission * bounds;
	}
	COLOR = vec4(surface, stone.a) * vertex_tint;
}
