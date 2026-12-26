shader_type canvas_item;

// A photographed inventory row burns away left to right along a ragged front.
// Per-row data rides in the vertex colour so every row is one draw call on one material:
// r = across the row (0 left .. 1 right), g = down the row, b = burn progress, a = ignition heat.
// Godot multiplies vertex colour by modulate: the painter and its parents must stay unmodulated.
varying vec4 row;

// Row width over height, so the noise grain stays round on a long thin row.
uniform float aspect = 8.0;

void vertex() {
	row = COLOR;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	vec2 q = vec2(row.r * aspect, row.g) * 2.6;
	float grain = noise(q) * 0.62 + noise(q * 2.7 + 7.3) * 0.38;
	// The front runs from just before the left edge to just past the right one, so p = 0 and p = 1 are whole and gone.
	float front = row.b * 1.5 - 0.25;
	float place = row.r + (grain - 0.5) * 0.42 + (row.g - 0.5) * 0.06;
	float d = place - front;
	if (d < 0.0) {
		discard;
	}
	float edge = 1.0 - smoothstep(0.0, 0.035, d);
	float scorch = 1.0 - smoothstep(0.02, 0.17, d);
	vec3 col = src.rgb * mix(1.0, 0.28, scorch);
	col = mix(col, col + vec3(1.0, 0.45, 0.12) * 0.45, row.a);
	vec3 hot = mix(vec3(0.95, 0.28, 0.05), vec3(1.0, 0.93, 0.68), edge * edge);
	col = mix(col, hot, edge * step(0.0005, row.b));
	COLOR = vec4(col, src.a);
}
