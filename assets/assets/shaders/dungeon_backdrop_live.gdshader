shader_type canvas_item;

// Dungeon picker backdrop in one pass: the painting, the dark backing that used to be two full-screen
// ColorRects, the sealed (locked) look, the pull toward the gate on Descend, and the living layers.
// Backdrops are pixel art: every displacement and every noise cell is snapped to the painting's own
// texel grid, and added light is posterized, so nothing swims between pixels.

uniform vec3 scrim_color : source_color = vec3(0.047, 0.071, 0.125);
// Navy tint, then black dimming: together they keep the panel text readable over the painting.
uniform float scrim_mix : hint_range(0.0, 1.0) = 0.20;
uniform float scrim_black : hint_range(0.0, 1.0) = 0.18;
uniform float desaturate : hint_range(0.0, 1.0) = 0.0;
uniform float exposure : hint_range(0.0, 2.0) = 1.0;
// Pull toward the gate: focus in whole-texture UV, zoom 1 = rest.
uniform vec2 focus = vec2(0.5, 0.6);
uniform float zoom : hint_range(1.0, 2.0) = 1.0;
// Gate flare around the focus, 0..1.
uniform float flare : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flare_color : source_color = vec3(1.0, 0.78, 0.46);

// Living layers. R = fog, G = water, B = light flicker, A = airborne motes; a small per-dungeon mask.
uniform sampler2D fx_mask : filter_linear, repeat_disable;
uniform float fx_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec3 light_color : source_color = vec3(1.0, 0.62, 0.30);
uniform vec3 fog_color : source_color = vec3(0.55, 0.62, 0.70);
// Fog drift direction and speed in texels per second.
uniform vec2 fog_drift = vec2(6.0, 0.0);
// Motes: embers, dust, spores or snow carried through the air, one speck per grid cell at most.
uniform vec3 mote_color : source_color = vec3(1.0, 0.85, 0.6);
uniform vec2 mote_drift = vec2(0.0, -8.0);
// Share of grid cells that hold a speck; 0 switches the layer off.
uniform float mote_density : hint_range(0.0, 1.0) = 0.0;
// Seconds between lightning strikes over the light mask; 0 = no storm.
uniform float strike_period = 0.0;

// Planes. Distance of every texel, 0 nearest to 1 farthest (production/scene_depth_20261208). The camera
// moves around the pivot distance: nearer parts travel one way, farther ones the other, so the painting
// turns like a set seen past its own arches. camera is in UV at one unit of distance from the pivot.
uniform sampler2D depth_map : hint_default_black, filter_linear, repeat_disable;
uniform float depth_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec2 camera = vec2(0.0);
uniform float pivot : hint_range(0.0, 1.0) = 0.6;
// Nearer than the pivot travels this many times further per unit of distance, as near things do.
uniform float near_gain = 2.2;
// The Descend dolly: near planes grow faster than far ones, so the view flies in past the arches.
uniform float push : hint_range(0.0, 1.0) = 0.0;
// Far air takes on the fog colour, so the back of the scene sinks away from its near arches.
uniform float far_haze : hint_range(0.0, 1.0) = 0.0;
// Light through the gate: slow posterized shafts fanning from the focus, hidden behind near planes.
uniform float ray_strength : hint_range(0.0, 1.0) = 0.0;

const float POSTERIZE = 24.0;

// COLOR in fragment() already holds the unzoomed texture sample, so the node tint comes from the vertex colour.
varying vec4 vertex_color;

void vertex() {
	vertex_color = COLOR;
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

// Arithmetic hash: stays stable at the large cell indices that drifting motes reach, where sin() loses precision.
vec3 hash3(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

// One parallax layer of square specks `size` texels wide; each grid cell holds at most one, which
// sways with its row and fades in and out on its own beat. Positions stay on whole texels.
float mote_layer(vec2 cell, float t, vec2 drift, float grid, float size, float seed) {
	vec2 p = cell - drift * t;
	p.x += sin(t * 0.7 + floor(p.y / grid) * 1.9 + seed) * grid * 0.3;
	vec2 id = floor(p / grid);
	vec3 h = hash3(id + seed);
	if (h.z > mote_density) {
		return 0.0;
	}
	vec2 d = floor(p - id * grid) - floor(h.xy * (grid - size));
	if (min(d.x, d.y) < 0.0 || max(d.x, d.y) >= size) {
		return 0.0;
	}
	float beat = sin(t * (0.8 + h.x * 1.6) + h.y * 6.2832);
	return smoothstep(-0.4, 0.6, beat);
}

void fragment() {
	vec2 texel = TEXTURE_PIXEL_SIZE;
	vec2 framed = focus + (UV - focus) / zoom;
	vec2 uv = framed;
	float depth = pivot;
	if (depth_strength > 0.0) {
		// A texel shows the painting at the place whose own distance carries it here: looked up from the
		// shifted place, so a near edge keeps its outline instead of smearing over the far plane.
		// Two steps are enough on a texel-snapped painting; each costs a dependent texture read.
		for (int i = 0; i < 2; i++) {
			depth = texture(depth_map, clamp(uv, vec2(0.0), vec2(1.0))).r;
			float grow = 1.0 + push * (0.55 - depth) * 0.6;
			float n = depth - pivot;
			n *= n < 0.0 ? near_gain : 1.0;
			uv = focus + (framed - focus) / grow - camera * n * depth_strength;
		}
		uv = clamp(uv, texel * 0.5, vec2(1.0) - texel * 0.5);
	}
	vec2 cell = floor(uv / texel);
	vec4 fx = fx_strength > 0.0 ? texture(fx_mask, uv) * fx_strength : vec4(0.0);
	float t = TIME;
	if (fx.g > 0.004) {
		// Ripples move whole texels sideways in rows two texels tall.
		float row = floor(cell.y * 0.5);
		float wave = sin(row * 0.55 + t * 1.6) + 0.5 * sin(row * 1.37 - t * 2.3);
		cell.x += floor(wave * fx.g * 1.6 + 0.5);
	}
	vec4 base = texture(TEXTURE, (cell + 0.5) * texel);
	vec3 rgb = base.rgb;
	float added = 0.0;
	vec3 tint = vec3(0.0);
	if (fx.b > 0.004) {
		// Light breathes together across one source, with a little per-region grain.
		float slow = noise(vec2(t * 2.1, 3.7)) * 0.7 + noise(vec2(t * 5.3, 11.0)) * 0.3;
		float grain = noise(cell * 0.06 + vec2(t * 0.8, 0.0));
		float flick = (slow - 0.5) * 0.9 + (grain - 0.5) * 0.25;
		float gain = floor(flick * fx.b * POSTERIZE + 0.5) / POSTERIZE;
		rgb *= 1.0 + gain * 0.55;
		tint += light_color * max(gain, 0.0) * 0.22;
		if (strike_period > 0.0) {
			// A strike every period, its start jittered per cycle: a hard flash and a weaker second one.
			float cycle = floor(t / strike_period);
			float s = t - cycle * strike_period - hash(vec2(cycle, 7.0)) * strike_period * 0.6;
			float strike = s < 0.0 ? 0.0 : exp(-s * 16.0) + 0.7 * step(0.16, s) * exp(-(s - 0.16) * 12.0);
			rgb *= 1.0 + strike * fx.b * 1.4;
			tint += light_color * strike * fx.b * 0.3;
		}
	}
	if (fx.r > 0.004) {
		// Fog cells are four texels wide so the wisps read as painted clusters, not blur; the second
		// bank moves faster so the fog has depth instead of sliding as one sheet.
		vec2 near = floor((cell - fog_drift * t) / 4.0);
		vec2 far = floor((cell - fog_drift * t * 1.8 + vec2(37.0, 11.0)) / 4.0);
		float n = noise(near * vec2(0.09, 0.22)) * 0.6 + noise(far * vec2(0.21, 0.37)) * 0.4;
		float fog = smoothstep(0.30, 0.80, n) * fx.r;
		added = floor(fog * 0.62 * POSTERIZE + 0.5) / POSTERIZE;
		rgb = mix(rgb, fog_color * (0.55 + 0.45 * max(max(rgb.r, rgb.g), rgb.b)), added);
	}
	if (far_haze > 0.0) {
		float haze = floor(far_haze * smoothstep(0.30, 1.0, depth) * POSTERIZE + 0.5) / POSTERIZE;
		rgb = mix(rgb, fog_color * (0.50 + 0.50 * max(max(rgb.r, rgb.g), rgb.b)), haze);
	}
	if (ray_strength > 0.0 && fx_strength > 0.0) {
		vec2 from = (uv - focus) * vec2(texel.y / texel.x, 1.0);
		float angle = atan(from.y, from.x);
		float shafts = noise(vec2(angle * 9.0, t * 0.11)) * 0.65 + noise(vec2(angle * 23.0 + 5.0, -t * 0.07)) * 0.35;
		float reach = 1.0 - smoothstep(0.05, 0.62, length(from));
		float open_air = smoothstep(0.25, 0.70, depth);
		float shaft = smoothstep(0.52, 0.85, shafts) * reach * open_air * ray_strength * fx_strength;
		tint += mix(fog_color, light_color, 0.6) * floor(shaft * POSTERIZE + 0.5) / POSTERIZE * 0.55;
	}
	if (fx.a > 0.004 && mote_density > 0.0) {
		float m = max(mote_layer(cell, t, mote_drift, 18.0, 3.0, 0.0), 0.6 * mote_layer(cell, t, mote_drift * 0.55, 11.0, 2.0, 71.0));
		tint += mote_color * m * fx.a;
	}
	if (depth_strength > 0.0 && mote_density > 0.0 && fx_strength > 0.0) {
		// A sparse layer in front of the painting, nearer than its nearest arch: bigger specks that travel
		// past faster than anything painted.
		vec2 near_cell = floor(framed / texel) + camera * (0.9 + pivot) * near_gain * depth_strength / texel;
		float m = mote_layer(near_cell, t, mote_drift * 1.7, 46.0, 5.0, 137.0);
		tint += mote_color * m * 0.7 * fx_strength * min(1.0, mote_density * 3.0);
	}
	if (fx.g > 0.004) {
		// Sparse glints on bright water pixels.
		float lum = dot(rgb, vec3(0.299, 0.587, 0.114));
		float glint = step(0.985, hash(floor(cell / 2.0) + floor(t * 3.0))) * smoothstep(0.25, 0.55, lum) * fx.g;
		tint += light_color * glint * 0.35;
	}
	rgb += tint;
	if (flare > 0.0) {
		vec2 d = ((cell + 0.5) * texel - focus) * vec2(texel.y / texel.x, 1.0);
		float ring = 1.0 - smoothstep(0.0, 0.32, length(d));
		// Light falls on the painted stone, with a little left over for the black depths of the gate.
		float level = floor(ring * flare * POSTERIZE) / POSTERIZE;
		rgb = rgb * (1.0 + flare_color * level * 2.0) + flare_color * level * 0.12;
	}
	float luma = dot(rgb, vec3(0.299, 0.587, 0.114));
	rgb = mix(rgb, vec3(luma), desaturate);
	// Sealed: painted flames would turn into pale grey blobs, so the brightest pixels sink with the colour.
	rgb *= 1.0 - desaturate * 0.5 * smoothstep(0.45, 0.9, luma);
	rgb = mix(rgb, scrim_color, scrim_mix) * (1.0 - scrim_black) * exposure;
	COLOR = vec4(rgb * vertex_color.rgb, base.a * vertex_color.a);
}
