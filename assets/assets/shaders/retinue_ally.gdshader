shader_type canvas_item;

// Allied retinue figure (design summons_totems_2026_12_05 §10): a soft glow of the summoner's
// magic breathes around the silhouette and drifts upward like cold fire, so a friend reads apart
// from a foe without a drawn outline. Spirits are a translucent ghost lit at their edges; totems
// breathe with a pulse of their own light; every ally leaves the field through the same dissolve,
// whose burning edge takes the aura colour.
// rim_texels is 2 screen px in texels (the owner sets it from the drawn scale); the aura reaches
// aura_spread of those. cell_texels is the drawn cell (an atlas frame, a walk cell or a whole
// picture): samples outside it count as empty, so a neighbouring atlas frame never glows in.

uniform vec4 aura_color : source_color = vec4(0.56, 1.0, 0.50, 0.55);
uniform float aura_strength = 1.0;
uniform float aura_spread = 3.5;
uniform float rim_texels = 4.0;
uniform vec2 cell_texels = vec2(0.0);
uniform bool spirit = false;
uniform vec4 spirit_tint : source_color = vec4(0.78, 0.86, 1.0, 1.0);
uniform float spirit_alpha = 0.58;
// Totems: 0 = no pulse. The glow follows the painted warm highlights (eyes, embers, brazier).
uniform vec4 pulse_color : source_color = vec4(1.0, 0.55, 0.18, 1.0);
uniform float pulse_strength = 0.0;
uniform float pulse_speed = 2.6;
// Ancestor totem: the painted flame above flame_top (UV y, just above the brazier rim) flickers,
// about ±15 % brightness and a 1-2 px sideways wobble at a 1080 px wide screen, at 6-10 Hz.
uniform float flame_flicker = 0.0;
uniform float flame_top = 0.16;
uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;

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

// Keep TEXTURE sampling in fragment() to avoid builtin sampler arguments on Compatibility.
bool cell_contains(vec2 uv, vec2 cell_min, vec2 cell_max) {
	if (any(lessThan(uv, cell_min)) || any(greaterThan(uv, cell_max))) {
		return false;
	}
	return true;
}

void fragment() {
	vec2 uv = UV;
	float flame = 0.0;
	if (flame_flicker > 0.0) {
		flame = (1.0 - smoothstep(flame_top - 0.025, flame_top, uv.y)) * flame_flicker;
		// 9 Hz, phase climbing the flame so it licks instead of sliding as one piece.
		uv.x += sin(TIME * 56.5 - uv.y * 40.0) * 0.0065 * flame;
	}
	vec2 cell_uv = cell_texels.x > 0.0 ? cell_texels * TEXTURE_PIXEL_SIZE : vec2(1.0);
	vec2 cell_min = floor(UV / cell_uv + 1e-4) * cell_uv;
	vec2 cell_max = cell_min + cell_uv;
	if (spirit) {
		// A slow sideways shiver, stronger toward the top, so the ghost never stands perfectly still.
		uv.x += sin(TIME * 2.3 + UV.y / max(TEXTURE_PIXEL_SIZE.y, 1e-6) * 0.045) * TEXTURE_PIXEL_SIZE.x * 1.6;
	}
	vec4 col = texture(TEXTURE, uv);
	col.a *= step(cell_min.x, uv.x) * step(uv.x, cell_max.x);
	if (pulse_strength > 0.0) {
		float luma = dot(col.rgb, vec3(0.299, 0.587, 0.114));
		float warm = smoothstep(0.30, 0.65, luma) * smoothstep(0.05, 0.25, col.r - col.b);
		float beat = 0.55 + 0.45 * sin(TIME * pulse_speed);
		col.rgb += pulse_color.rgb * warm * beat * pulse_strength;
	}
	if (flame > 0.0) {
		// After the pulse so the visible flame swings the full ±15 %: a full-amplitude 8 Hz wave whose
		// phase drifts at 1.3 Hz, so the beat wanders between about 7 and 9 Hz instead of ticking.
		float flicker = sin(TIME * 50.27 + 0.8 * sin(TIME * 8.17));
		col.rgb *= 1.0 + 0.15 * flicker * flame * smoothstep(0.05, 0.25, col.r - col.b);
	}
	vec2 reach = TEXTURE_PIXEL_SIZE * rim_texels * aura_spread;
	// Two rings of neighbours. The inner one also finds the silhouette's own edge for the ghost light.
	float near = 0.0;
	float far = 0.0;
	for (int i = 0; i < 12; i++) {
		float angle = float(i) * 0.5236;
		vec2 dir = vec2(cos(angle), sin(angle));
		// The outer ring leans downward, so the glow it paints climbs above the head like fire.
		vec2 far_uv = uv + dir * reach + vec2(0.0, reach.y * 0.45);
		if (cell_contains(far_uv, cell_min, cell_max)) {
			far += texture(TEXTURE, far_uv).a;
		}
		if (i % 2 == 0) {
			vec2 near_uv = uv + dir * reach * 0.35;
			if (cell_contains(near_uv, cell_min, cell_max)) {
				near += texture(TEXTURE, near_uv).a;
			}
		}
	}
	near /= 6.0;
	far /= 12.0;
	vec2 texel_pos = UV / TEXTURE_PIXEL_SIZE;
	// Wisps: noise in texel space scrolling upward; the breath is slow and shared by the figure.
	float wisp = cloud_noise(texel_pos / (rim_texels * 5.0) + vec2(0.0, TIME * 1.4)) * 0.6
		+ cloud_noise(texel_pos / (rim_texels * 2.2) + vec2(TIME * 0.3, TIME * 2.6)) * 0.4;
	float breath = 0.82 + 0.18 * sin(TIME * 1.7);
	float glow = smoothstep(0.02, 0.55, max(near, far * 0.85)) * (0.45 + 0.55 * smoothstep(0.0, 0.6, near));
	float aura_a = glow * (1.0 - col.a) * aura_color.a * aura_strength * breath * (0.55 + 0.75 * wisp);
	aura_a = clamp(aura_a, 0.0, 1.0);
	if (spirit) {
		float grey = dot(col.rgb, vec3(0.299, 0.587, 0.114));
		col.rgb = mix(col.rgb, vec3(grey), 0.55) * spirit_tint.rgb;
		// Ghost light: the body's own edge (where the inner ring already sees transparency) glows.
		float edge_light = col.a * (1.0 - smoothstep(0.55, 0.98, near));
		col.rgb = mix(col.rgb, aura_color.rgb * 1.25, edge_light * 0.7);
		col.a *= mix(spirit_alpha, 0.9, edge_light) * (0.88 + 0.12 * wisp);
		aura_a *= 0.85;
	}
	float out_a = col.a + aura_a * (1.0 - col.a);
	vec3 out_rgb = (col.rgb * col.a + aura_color.rgb * aura_a * (1.0 - col.a)) / max(out_a, 1e-4);
	vec4 result = vec4(out_rgb, out_a);
	if (dissolve_amount > 0.0) {
		// Texel space keeps the grain the same inside a 384 px atlas cell and a whole totem picture.
		float noise = cloud_noise(texel_pos / 30.0) * 0.7 + cloud_noise(texel_pos / 12.0) * 0.3;
		float edge = smoothstep(dissolve_amount - 0.12, dissolve_amount, noise);
		result.a *= edge;
		result.rgb = mix(aura_color.rgb * 1.3, result.rgb, smoothstep(dissolve_amount, dissolve_amount + 0.10, noise));
	}
	COLOR = result * item_color;
}
