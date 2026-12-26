shader_type canvas_item;
render_mode unshaded;

uniform sampler2D threads : filter_linear_mipmap, repeat_enable;
uniform sampler2D stars : filter_linear_mipmap, repeat_disable;
uniform vec4 scar_color : source_color = vec4(0.25, 0.9, 0.4, 1.0);
uniform vec2 rect_size = vec2(256.0);
uniform float variation = 0.0;
uniform bool text_mode = false;
uniform bool reduced_motion = false;
uniform bool reduced_flashes = false;
uniform float glyph_height : hint_range(0.0, 64.0) = 0.0;

vec2 optical_glint(vec2 delta, float extent) {
	if (max(abs(delta.x), abs(delta.y)) > extent) {
		return vec2(0.0);
	}
	// Retain the photographic rays; a compact white core and softer colored halo survive small UI sizes.
	float rays = texture(stars, vec2(0.254, 0.607) + delta / extent * 0.025).r * 6.5;
	float core = exp(-dot(delta, delta) / 0.85);
	float halo = exp(-dot(delta, delta) / (extent * extent * 0.19));
	return vec2(max(rays, core), halo * 0.48);
}

float ribbon_wave(float x, float phase, float clock) {
	// Several pixels of continuous displacement make the authored strands visibly breathe.
	return sin(x * 6.2831853 + clock * 0.64 + phase) * 2.8
		+ sin(x * 12.5663706 - clock * 0.43 + phase) * 1.2;
}

float ribbon(vec2 px, float center, float row, float phase, float clock, float drift) {
	float x = px.x / max(rect_size.x, 1.0);
	float y = (px.y - center - ribbon_wave(x, phase, clock)) / 22.0;
	return texture(threads, vec2(mix(0.025, 0.975, x) + drift, 0.145 + row * 0.19 + y * 0.15)).r
		* (1.0 - smoothstep(0.42, 0.5, abs(y)));
}

void fragment() {
	vec2 px = UV * rect_size;
	float clock = reduced_motion ? 0.0 : TIME;
	float drift = sin(clock * 0.37 + variation) * 0.055;
	float filament;
	vec2 glint;
	float haze;
	if (text_mode) {
		float row = mod(floor(abs(variation)), 5.0);
		float taper = smoothstep(0.0, 0.08, UV.x) * smoothstep(0.0, 0.12, 1.0 - UV.x);
		float upper = 7.0;
		float lower = rect_size.y - 7.0;
		filament = max(ribbon(px, upper, row, variation, clock, drift),
			ribbon(px, lower, 0.0, variation + 2.1, clock, -drift)) * 11.0 * taper;
		// Glints follow actual bright crossings in the sampled strips, including their displacement.
		vec2 knot = vec2(0.73, 0.16);
		if (row > 3.5) { knot = vec2(0.57, 0.90); }
		else if (row > 2.5) { knot = vec2(0.73, 0.69); }
		else if (row > 1.5) { knot = vec2(0.17, 0.53); }
		else if (row > 0.5) { knot = vec2(0.22, 0.33); }
		float x1 = (knot.x - 0.025 - drift) / 0.95;
		float y1 = upper + (knot.y - 0.145 - row * 0.19) / 0.15 * 22.0 + ribbon_wave(x1, variation, clock);
		float x2 = (0.73 - 0.025 + drift) / 0.95;
		float y2 = lower + 0.015 / 0.15 * 22.0 + ribbon_wave(x2, variation + 2.1, clock);
		glint = max(optical_glint(px - vec2(x1 * rect_size.x, y1), 10.0),
			optical_glint(px - vec2(x2 * rect_size.x, y2), 8.0));
		haze = exp(-pow((px.y - rect_size.y * 0.5) / max(rect_size.y * 0.6, 1.0), 2.0)) * taper * 0.065;
		// Native ItemList text sits above this child canvas; leave its glyph box fully untouched.
		float safe = glyph_height > 0.0 ? smoothstep(glyph_height * 0.5, glyph_height * 0.5 + 3.0, abs(px.y - rect_size.y * 0.5)) : 1.0;
		filament *= safe;
		glint *= safe;
		haze *= glyph_height > 0.0 ? 0.0 : 1.0;
	} else {
		float band = clamp(min(rect_size.x, rect_size.y) * 0.14, 7.0, 38.0);
		float radius = band * 0.95;
		vec2 centered = px - rect_size * 0.5;
		// Rounded-box distance bends the long raster strands through the corners.
		vec2 corner = abs(centered) - (rect_size * 0.5 - vec2(radius));
		float edge = radius - length(max(corner, vec2(0.0))) - min(max(corner.x, corner.y), 0.0);
		float along = atan(centered.y / rect_size.y, centered.x / rect_size.x) / 6.2831853 + 0.5;
		// Two broad bows let the authored crossing strands wander inward instead of tracing a rigid rim.
		float bow = band * (0.22 * sin(along * 12.5663706 + variation + clock * 0.55) + 0.12 * sin(along * 6.2831853 - clock * 0.39 + 0.8));
		float across = clamp((edge - bow) / band, 0.0, 1.0);
		float mask = smoothstep(0.0, 1.0, edge) * (1.0 - smoothstep(band * 0.9, band, edge));
		filament = texture(threads, vec2(along + drift, 0.07 + across * 0.15)).r * 7.0 * mask;
		haze = exp(-pow((edge - band * 0.48 - bow * 0.4) / band, 2.0)) * 0.12 * smoothstep(0.0, 3.0, edge);
		float inset = band * (0.58 + 0.10 * sin(clock * 0.55 + variation));
		float extent = clamp(min(rect_size.x, rect_size.y) * 0.06, 5.0, 18.0);
		glint = max(optical_glint(px - vec2(inset, inset * 1.2), extent), optical_glint(px - vec2(rect_size.x - inset * 0.8, inset), extent * 0.8));
		glint = max(glint, optical_glint(px - vec2(inset * 1.1, rect_size.y - inset * 0.9), extent * 0.9));
		glint = max(glint, optical_glint(px - vec2(rect_size.x - inset, rect_size.y - inset * 1.1), extent));
	}
	float beat = (reduced_motion || reduced_flashes) ? 0.95 : 0.95 + 0.05 * sin(clock * 0.6 + variation);
	float coverage = clamp(filament + (glint.x + glint.y) * beat + haze, 0.0, 1.0);
	vec3 light = mix(scar_color.rgb, vec3(1.0), smoothstep(0.12, 0.85, glint.x) * 0.96);
	COLOR = vec4(light, coverage);
}
