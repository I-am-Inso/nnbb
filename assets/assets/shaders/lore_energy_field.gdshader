shader_type canvas_item;
render_mode unshaded, blend_mix;

group_uniforms lore_energy;
uniform sampler2D energy_texture : source_color, hint_default_black, filter_linear, repeat_disable;
uniform bool use_energy_texture = false;
uniform bool cinematic = false;
uniform bool quiet = false;
uniform float local_time = 0.0;
uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform float impact : hint_range(0.0, 1.0) = 0.0;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float darken : hint_range(0.0, 1.0) = 0.0;
uniform float aspect : hint_range(0.1, 4.0) = 1.0;
uniform vec4 filament_color : source_color = vec4(0.81, 0.73, 0.98, 1.0);
group_uniforms;
group_uniforms fog_admission;
uniform bool use_fog_mask = false;
uniform sampler2D fog_mask : hint_default_black, filter_linear, repeat_disable;
uniform vec2 fog_grid_size = vec2(1.0);
uniform float fog_phase : hint_range(0.0, 1.0) = 1.0;
uniform vec4 world_rect = vec4(0.0, 0.0, 1.0, 1.0);
group_uniforms;
varying vec4 vertex_tint;

void vertex() {
	vertex_tint = COLOR;
}

float cloud(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(cell, vec2(127.1, 311.7)), dot(cell + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(cell + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(cell + vec2(1.0), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	float t = quiet ? 0.0 : local_time;
	vec2 p = (UV - vec2(0.5, cinematic ? 0.46 : 0.5)) * vec2(aspect, 1.0) * 2.0;
	float r = length(p);
	float angle = atan(p.y, p.x);
	float peak = quiet ? impact * 0.12 : impact;
	float pulse = quiet ? 0.5 : 0.5 + 0.5 * sin(t * (1.4 + charge * 3.0));
	float mist = cloud(p * 4.5 + vec2(t * 0.045, -t * 0.065));
	mist = mist * 0.68 + cloud(p * 11.0 - vec2(t * 0.07, 0.0)) * 0.32;
	float wires = 0.0;
	float ink = 0.0;
	// Unequal open winding paths avoid a mechanically perfect halo; no fake lettering.
	for (int i = 0; i < 5; i++) {
		float seed = float(i) * 1.731;
		float turn = angle * (2.0 + mod(float(i), 2.0)) + seed + t * (0.17 + float(i) * 0.028);
		float path = 0.34 + float(i) * 0.058 + sin(turn) * (0.07 + charge * 0.035);
		path += sin(angle * 7.0 - t * 0.19 + seed) * 0.019;
		// Charge draws the strands inward, followed by an outward impact shell.
		path *= 1.0 - charge * 0.23;
		path += peak * (0.15 + float(i) * 0.19);
		float d = abs(r - path);
		float broken = smoothstep(-0.45, 0.7, sin(angle * 2.0 - t * 0.32 + seed));
		float wire_width = cinematic ? 0.0038 : max(fwidth(r) * 0.85, 0.006);
		float core = cinematic ? exp(-d * 260.0) : 1.0 - smoothstep(0.0, wire_width, d);
		float wire = (core + exp(-d * 62.0) * 0.14) * broken;
		wires += wire;
		ink += exp(-d * 32.0) * broken;
	}
	float envelope = 1.0 - smoothstep(0.66, 1.02 + peak * 0.7, r);
	float smoke = smoothstep(0.25, 0.85, mist) * envelope;
	float painted_ink = 0.0;
	vec3 painted_rgb = vec3(0.0);
	if (use_energy_texture) {
		vec2 warp = vec2(sin(UV.y * 17.0 + t * 0.24), cos(UV.x * 13.0 - t * 0.21)) * (quiet ? 0.0 : 0.009);
		vec4 painted = texture(energy_texture, clamp(UV + warp, vec2(0.002), vec2(0.998)));
		painted_ink = painted.a * envelope;
		painted_rgb = painted.rgb;
	}
	float remaining = 1.0 - dissolve;
	float light = min(wires, 1.3) * (0.55 + charge * 0.45) * remaining;
	if (!cinematic) {
		light *= 0.30 + charge * 0.40;
	}
	float opacity = clamp(ink * 0.42 + smoke * (0.32 + charge * 0.23) + painted_ink * 0.6, 0.0, 0.9);
	vec3 rgb = mix(vec3(0.012, 0.009, 0.022), painted_rgb * 0.52, painted_ink * 0.6);
	rgb = mix(rgb, filament_color.rgb, clamp(light, 0.0, 1.0));
	rgb += vec3(0.96, 0.84, 0.57) * light * light * 0.22;
	opacity = max(opacity * remaining, min(light, 1.0));
	if (cinematic) {
		float curtain = smoothstep(0.0, 0.9, local_time) * 0.88 * (1.0 - dissolve);
		// The peak darkens the entire viewport, including corners, without a screen copy.
		opacity = max(opacity, max(curtain, peak * 0.98));
		rgb = mix(rgb, vec3(0.008, 0.005, 0.015), clamp(peak * 0.84 + darken, 0.0, 1.0));
		opacity = max(opacity, darken * (1.0 - dissolve));
	} else {
		vec2 edge = min(UV, vec2(1.0) - UV);
		opacity *= smoothstep(0.0, 0.1, min(edge.x, edge.y));
		opacity *= (0.42 + charge * 0.38) * (0.94 + pulse * charge * 0.06);
	}
	if (use_fog_mask && !cinematic) {
		// Match the floor's exact admission, including hard-secret and outside-grid cover.
		vec2 tile = floor((world_rect.xy + UV * world_rect.zw) / 72.0);
		vec4 exact = texture(fog_mask, (tile + vec2(0.25)) / fog_grid_size);
		float admission = (1.0 - clamp(mix(exact.r, exact.g, fog_phase), 0.0, 1.0)) * (1.0 - step(0.75, exact.g));
		float bounds = step(0.0, tile.x) * step(0.0, tile.y) * (1.0 - step(fog_grid_size.x, tile.x)) * (1.0 - step(fog_grid_size.y, tile.y));
		opacity *= admission * bounds;
	}
	COLOR = vec4(rgb, opacity) * vertex_tint;
}
