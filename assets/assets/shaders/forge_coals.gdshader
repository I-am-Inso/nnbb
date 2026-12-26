shader_type canvas_item;

// Redraws the coal grate of the Blacksmith frame over itself: only hot coal pixels breathe, and the air
// above them wavers. Reads only its own texture, so it adds no screen copy.

// Normalized region of the grate inside the frame texture (x, y, w, h); UV arrives in whole-texture space.
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);
// 0 at rest, 1 when the forge is ready: brighter, faster coals.
uniform float heat : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 local = (UV - region.xy) / region.zw;
	float t = TIME * (1.0 + heat * 0.6);
	// Haze lives in the openings between the rails (the strip's middle band) and fades at its edges.
	float band = smoothstep(0.22, 0.40, local.y) * smoothstep(0.88, 0.70, local.y);
	float wave = sin(local.y * 46.0 - t * 3.1 + local.x * 9.0) + 0.6 * sin(local.y * 83.0 - t * 4.7 - local.x * 21.0);
	vec2 uv = UV + vec2(wave * 0.55 * band * TEXTURE_PIXEL_SIZE.x, 0.0);
	vec4 base = texture(TEXTURE, uv);
	// Coals are bright and saturated; the rust on the rails is the same hue but much darker.
	float hot = smoothstep(0.38, 0.80, base.r) * smoothstep(0.12, 0.42, base.r - base.b);
	float breath = noise(vec2(local.x * 14.0, t * 0.9)) * 0.65 + noise(vec2(local.x * 41.0 + 7.0, local.y * 6.0 + t * 1.7)) * 0.35;
	float glow = hot * (breath - 0.42) * (0.55 + heat * 0.45);
	vec3 rgb = base.rgb * (1.0 + glow) + vec3(1.0, 0.45, 0.12) * hot * breath * (0.10 + heat * 0.12);
	COLOR = vec4(rgb, base.a) * COLOR;
}
