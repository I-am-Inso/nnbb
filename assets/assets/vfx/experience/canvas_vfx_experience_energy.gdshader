shader_type canvas_item;
render_mode unshaded, blend_add;

group_uniforms animation;
uniform float clock = 0.0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float strength : hint_range(0.0, 2.0) = 1.0;
uniform float seed = 0.0;
// 0: travelling orb, 1: absorption ring, 2: explosion, 3: inward vortex.
uniform int effect_kind : hint_range(0, 3) = 0;
uniform bool reduced_motion = false;
uniform bool reduced_flashes = false;
group_uniforms artwork;
// Assign the complete artwork atlas as TEXTURE; this region is normalized.
uniform vec4 atlas_region = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 energy_color : source_color = vec4(1.0, 0.64, 0.22, 1.0);
uniform vec4 hot_color : source_color = vec4(1.0, 0.95, 0.80, 1.0);
group_uniforms;

varying vec4 effect_modulate;

void vertex() {
	effect_modulate = COLOR;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float t = reduced_motion ? 0.0 : clock;
	float turn = t * 0.34 + seed;
	float scale = 1.0;
	if (effect_kind == 1) {
		scale = mix(1.35, 0.92, progress);
		turn *= -0.55;
	} else if (effect_kind == 2) {
		scale = mix(1.8, 0.88, progress);
		turn *= 0.24;
	} else if (effect_kind == 3) {
		// Differential rotation bends painted fibers into a tightening spiral.
		turn = t * (1.1 + progress * 2.8) + (1.0 - r) * (2.0 + progress * 4.0) + seed;
		scale = mix(0.95, 1.6, progress);
	}
	float c = cos(turn);
	float s = sin(turn);
	vec2 art_uv = vec2(c * p.x - s * p.y, s * p.x + c * p.y) * scale * 0.5 + 0.5;
	// Clamp inside the chosen cell, then fade before its boundary: no atlas bleed.
	vec2 art_edge = min(art_uv, vec2(1.0) - art_uv);
	float art_clear = smoothstep(0.005, 0.09, min(art_edge.x, art_edge.y));
	vec4 art = texture(TEXTURE, atlas_region.xy + clamp(art_uv, vec2(0.005), vec2(0.995)) * atlas_region.zw);
	float silhouette = 1.0 - smoothstep(0.77, 0.99, r);
	// Broad drifting variation supports the painted smoke without radial spokes.
	float fibers = 0.5 + 0.5 * sin(p.x * 5.1 + sin(p.y * 3.7 - t * 0.6) + t * 0.9 + seed);
	float core = exp(-r * r * 34.0);
	float halo = exp(-r * r * 5.5);
	float detail = fibers * art.a * art_clear * 0.055;
	if (effect_kind == 1) {
		// The irregular absorption ring belongs to the artwork, not an analytic rim.
		core = 0.0;
		halo *= 0.08;
	} else if (effect_kind == 2) {
		core *= 0.70 * (1.0 - progress);
		detail *= 1.8;
	} else if (effect_kind == 3) {
		// Keep the center empty so energy visibly disappears into the hero.
		float throat = smoothstep(0.08, 0.26, r);
		art.a *= throat;
		detail *= throat;
		core = 0.0;
		halo *= throat * 0.08;
	}
	float painted = art.a * art_clear;
	float coverage = clamp(painted + core * 0.62 + halo * 0.10 + detail, 0.0, 1.0);
	// The painted smoke keeps only its light structure; the hue is the ember gold of the XP bar.
	float art_light = dot(art.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec3 color = energy_color.rgb * (0.55 + 0.85 * art_light);
	color = mix(color, hot_color.rgb, clamp(core + detail, 0.0, 0.84));
	float gain = strength * (reduced_flashes ? 0.60 : 1.0);
	COLOR = vec4(color, coverage * silhouette * gain * energy_color.a) * effect_modulate;
}
