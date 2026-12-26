shader_type canvas_item;

// Reveals a painting, logo or glyph behind a burning edge of light. progress 0 hides it, 1 shows
// it whole. dissolve = 0: the edge travels along `direction` (a light-wipe), roughened by noise;
// dissolve = 1: the image burns in from scattered noise islands (ink catching fire).
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float softness = 0.06;
uniform float edge_width = 0.025;
uniform vec4 edge_color : source_color = vec4(1.0, 0.74, 0.36, 1.0);
uniform float edge_boost = 2.2;
uniform float noise_amount = 0.22;
uniform float noise_scale = 5.0;
uniform vec2 direction = vec2(1.0, 0.0);
uniform float dissolve = 0.0;
uniform float seed = 0.0;
// A diagonal highlight band inside the image's alpha; parked off-image (< -0.4) when unused.
uniform float sweep_pos = -1.0;
uniform float sweep_width = 0.12;
uniform vec4 sweep_color : source_color = vec4(1.0, 0.93, 0.78, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int k = 0; k < 4; k++) {
		v += amp * vnoise(p);
		p *= 2.03;
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	// COLOR already holds the texture sample times the modulate (Godot 4 canvas_item); sampling
	// TEXTURE again would square the colour and darken the image until the material is removed.
	vec4 c = COLOR;
	float n = fbm(UV * noise_scale + vec2(seed * 13.7, seed * 5.3));
	vec2 dir = normalize(direction);
	// Directional field spans about 0..1 across the image whichever way the edge travels.
	float along = dot(UV - vec2(0.5), dir) / (abs(dir.x) * 0.5 + abs(dir.y) * 0.5) * 0.5 + 0.5;
	float field = mix(along * (1.0 - noise_amount) + n * noise_amount, n, dissolve);
	// The edge sweeps from just before the image (nothing shown) to just past it (all shown).
	float edge = mix(-softness - edge_width * 3.0, 1.0 + edge_width * 3.0, progress);
	float shown = 1.0 - smoothstep(edge - softness, edge, field);
	// A thin seam of light riding the edge (gaussian), never a wide wash.
	float seam = exp(-pow((field - edge) / max(edge_width, 0.001), 2.0));
	c.rgb += edge_color.rgb * seam * edge_boost * c.a;
	c.a *= clamp(max(shown, seam * 0.9), 0.0, 1.0);
	float band = 1.0 - smoothstep(0.0, sweep_width, abs(UV.x + UV.y * 0.45 - sweep_pos));
	c.rgb += sweep_color.rgb * band * 0.85 * c.a;
	COLOR = c;
}
