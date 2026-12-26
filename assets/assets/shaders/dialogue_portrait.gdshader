shader_type canvas_item;

// AnimatedSprite2D samples one cell of the expression atlas; mask in cell UVs.
uniform vec2 atlas_grid = vec2(3.0, 2.0);
uniform float warm_breath : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 cell_uv = fract(UV * atlas_grid);
	float radius = length(cell_uv - vec2(0.5));
	float mask = 1.0 - smoothstep(0.475, 0.495, radius);
	// Fragment COLOR already includes the sampled atlas and inherited modulation.
	vec4 face = COLOR;
	float edge = smoothstep(0.38, 0.47, radius) * (0.16 + warm_breath * 0.04);
	COLOR = vec4(face.rgb + vec3(0.22, 0.14, 0.055) * edge, face.a * mask);
}
