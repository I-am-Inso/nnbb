shader_type canvas_item;
render_mode unshaded;

// Re-project the painted lid about its hinge while the lower body stays fixed.
uniform float lid_open : hint_range(0.02, 1.0) = 1.0;
uniform vec4 atlas_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 hinge = vec2(0.438, -0.055);
uniform float light_amount : hint_range(0.0, 2.0) = 0.0;
uniform vec3 light_color = vec3(1.0, 0.72, 0.26);
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 local_uv = (UV - atlas_rect.xy) / atlas_rect.zw;
	float hinge_y = hinge.x + hinge.y * local_uv.x;
	if (local_uv.y < hinge_y) {
		local_uv.y = hinge_y + (local_uv.y - hinge_y) / max(lid_open, 0.02);
	}
	vec2 sample_uv = atlas_rect.xy + local_uv * atlas_rect.zw;
	float inside = step(0.0, local_uv.y) * step(local_uv.y, 1.0);
	vec4 painted = texture(TEXTURE, sample_uv);
	vec2 spill = (local_uv - vec2(0.52, hinge_y)) / vec2(0.48, 0.30);
	float light_mask = pow(max(0.0, 1.0 - length(spill)), 1.6);
	painted.rgb = painted.rgb * (vec3(1.0) + light_color * light_amount * light_mask * 2.4)
		+ light_color * light_amount * light_mask * 0.10;
	COLOR = painted * tint * inside;
}
