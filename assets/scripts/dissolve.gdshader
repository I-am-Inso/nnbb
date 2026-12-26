shader_type canvas_item;

// Enemy death dissolve. Drive dissolve_amount from 0.0 (fully visible) to
// 1.0 (fully dissolved) with a Tween in VFXManager.gd.

group_uniforms dissolve;
// 0 = fully visible, 1 = fully gone.
uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;
// Edge glow color shown at the burn boundary.
uniform vec4  edge_color  : source_color = vec4(0.8, 0.3, 0.1, 1.0);
// Width of the glowing edge band (in noise-space, range 0–0.3).
uniform float edge_width  : hint_range(0.0, 0.3) = 0.08;
uniform float softness : hint_range(0.0, 0.3) = 0.0;
uniform bool coherent_noise = false;
uniform bool respect_color = false;
group_uniforms;
varying vec4 item_color;

void vertex() {
	item_color = COLOR;
}

float cloud_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float cloud_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 blend = fract(p);
	blend = blend * blend * (3.0 - 2.0 * blend);
	return mix(mix(cloud_hash(cell), cloud_hash(cell + vec2(1.0, 0.0)), blend.x),
		mix(cloud_hash(cell + vec2(0.0, 1.0)), cloud_hash(cell + vec2(1.0)), blend.x), blend.y);
}

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	if (respect_color) {
		col *= item_color;
	}

	// Procedural noise from UV hash — no texture sample needed, compatible
	// with Compatibility renderer. Two octaves blended for visual variation.
	float n1 = fract(sin(dot(UV,       vec2(127.1, 311.7))) * 43758.5453);
	float n2 = fract(sin(dot(UV * 3.0, vec2(269.5, 183.3))) * 43758.5453);
	float noise = mix(n1, n2, 0.5);
	if (coherent_noise) {
		noise = cloud_noise(UV * 12.0) * 0.7 + cloud_noise(UV * 29.0) * 0.3;
	}

	float threshold      = dissolve_amount;
	float edge_threshold = dissolve_amount + edge_width;

	if (softness > 0.0) {
		float soft_threshold = mix(-softness, 1.0 + softness, dissolve_amount);
		col.a *= smoothstep(soft_threshold - softness, soft_threshold + softness, noise);
	} else if (noise < threshold) {
		// Pixel is dissolved — set alpha to zero (Compatibility-safe; no discard).
		col.a = 0.0;
	} else if (noise < edge_threshold && edge_width > 0.0) {
		// Pixel is in the glowing edge band. Blend from edge_color toward the
		// original sprite color as we move away from the dissolve front.
		float t = (noise - threshold) / edge_width;
		col = mix(edge_color * col.a, col, t);
	}

	COLOR = col;
}
