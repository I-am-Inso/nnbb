shader_type canvas_item;
// Living details for the painted main-menu ruin. Every effect is sampled on the
// painting's own texel grid (3-px blocks) and posterized, so motion keeps the
// semi-pixel look. The menu dims the painting through the vertex colour so the
// logo and buttons read; light (lantern, moon, lit mist) is added
// AFTER that dim, otherwise it would be dimmed with the stone and vanish.
// time_scale 0 freezes everything for reduced motion. Fireflies and leaves are
// drawn by MenuAmbience on top, as sprites that can wander and tumble.

uniform float time_scale = 1.0;
uniform float flicker = 1.0;
uniform vec2 tex_size = vec2(720.0, 1285.0);
uniform vec2 moon_center = vec2(278.0, 190.0);
uniform float moon_radius = 50.0;
uniform vec2 candle_center = vec2(556.0, 941.0);
uniform vec4 arch_rect = vec4(238.0, 676.0, 430.0, 1040.0);
uniform float ground_y = 1040.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		v += a * noise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

float posterize(float v, float steps) {
	return floor(v * steps) / steps;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	float t = TIME * time_scale;
	vec2 px = floor(UV * tex_size) + 0.5;
	vec2 blk = floor(px / 3.0);
	float lum = dot(base.rgb, vec3(0.299, 0.587, 0.114));
	vec3 col = base.rgb;
	vec3 light = vec3(0.0);

	// A cloud wisp crosses the moon every half minute and dims its light.
	float cloud_x = fract(t * 0.018) * 1.6 - 0.3;
	vec2 cp = (px - moon_center) / vec2(260.0, 70.0) - vec2(cloud_x * 3.0 - 1.5, 0.15);
	float cloud_mask = smoothstep(1.0, 0.2, length(cp));
	float cloud = 0.0;
	if (cloud_mask > 0.0) {
		cloud = fbm(blk * vec2(0.05, 0.11) + vec2(t * 0.04, 0.0)) * cloud_mask;
		cloud = posterize(clamp((cloud - 0.22) * 2.2, 0.0, 1.0), 4.0);
	}
	col = mix(col, vec3(0.16, 0.22, 0.27), cloud * 0.55);

	// Moon halo swells slowly and is veiled by the passing wisp.
	float md = length(px - moon_center);
	float halo = smoothstep(moon_radius * 3.2, moon_radius * 1.0, md) * step(moon_radius * 0.96, md);
	halo = posterize(halo, 5.0);
	float swell = 0.55 + 0.45 * sin(t * 0.31);
	light += vec3(0.85, 0.80, 0.58) * halo * halo * 0.20 * swell * (1.0 - cloud * 0.8);

	// Mist breathes through the arch opening; lit stone of the pillars stays clean.
	vec2 an = (px - arch_rect.xy) / (arch_rect.zw - arch_rect.xy);
	float inside = smoothstep(0.0, 0.14, an.x) * smoothstep(1.0, 0.86, an.x) * smoothstep(0.0, 0.25, an.y) * smoothstep(1.0, 0.86, an.y);
	float dark = 1.0 - smoothstep(0.18, 0.36, lum);
	float arch_mist = 0.0;
	if (inside > 0.0 && dark > 0.0) {
		arch_mist = fbm(blk * 0.07 + vec2(t * 0.045, -t * 0.012));
		arch_mist = posterize(clamp((arch_mist - 0.30) * 1.9, 0.0, 1.0), 5.0) * inside * dark;
	}
	light += vec3(0.40, 0.55, 0.60) * arch_mist * 0.42;

	// Ground fog rolls over the steps from the forest beyond the arch.
	float g = smoothstep(ground_y - 40.0, ground_y + 110.0, px.y) * smoothstep(tex_size.y + 40.0, tex_size.y - 120.0, px.y);
	float ground = 0.0;
	if (g > 0.0) {
		ground = fbm(blk * vec2(0.03, 0.08) + vec2(-t * 0.07, t * 0.01));
		ground = posterize(clamp((ground - 0.30) * 2.2, 0.0, 1.0), 5.0) * g;
	}
	light += vec3(0.30, 0.40, 0.46) * ground * 0.40;

	// The lantern at the arch foot breathes; reduced flashes keep a slow, shallow sway.
	float d = length(px - candle_center);
	float warm = posterize(smoothstep(150.0, 0.0, d), 6.0);
	// The same light licks the near stone of the steps.
	float spill = posterize(smoothstep(260.0, 40.0, length((px - candle_center) * vec2(0.8, 1.6))), 4.0) * (1.0 - dark * 0.4);
	if (warm > 0.0 || spill > 0.0) {
		float wobble = mix(0.5 + 0.5 * sin(t * 1.3), 0.55 + 0.25 * sin(t * 9.0 + sin(t * 3.7) * 2.0) + 0.2 * noise(vec2(t * 7.0, 3.0)), flicker);
		light += vec3(1.0, 0.55, 0.20) * warm * warm * 0.34 * (0.5 + 0.5 * wobble);
		light += vec3(0.9, 0.48, 0.18) * spill * 0.06 * (0.6 + 0.4 * wobble);
	}

	COLOR = vec4(col * tint.rgb + light * tint.a, base.a * tint.a);
}
