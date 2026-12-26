shader_type canvas_item;

// Battle backdrop in one pass: the lower-HUD ground fit, the stage light and the living air.
// Reserve the lower HUD by extending foreground floor, with no actor-only clamp.
uniform float source_ground : hint_range(0.1, 0.99) = 0.8;
uniform float display_ground : hint_range(0.1, 0.99) = 0.8;
// The walkable band in displayed UV: the back of the floor and the front ground line.
uniform float stage_far : hint_range(0.0, 1.0) = 0.74;
uniform float stage_near : hint_range(0.0, 1.0) = 0.86;
// Camera drift, in picture widths at the far wall. The band the fighters stand on never moves; the
// picture behind it shears away up to the wall's foot, everything above travels whole, and the floor
// in front of the band travels the other way.
uniform float camera = 0.0;
// Shared with FightStage: its safe camera pose is derived from this exact source-UV margin.
uniform float picture_width : hint_range(1.0, 2.0) = 1.08;
// The top of the part that never moves, in displayed UV. On a level floor it is the back of the band;
// on a sloped one it is higher, so nothing under any fighter travels.
uniform float still_far : hint_range(0.0, 1.0) = 0.74;
// How far above that the wall's foot is, in displayed UV.
uniform float wall_rise : hint_range(0.02, 0.6) = 0.24;
// How far the picture behind the band sinks into the fog colour, strongest from the wall's foot up.
// Dark near planes and fully drawn fighters then stand out against it.
uniform float far_haze : hint_range(0.0, 1.0) = 0.0;
// Share of white in that haze: far air reads lighter and greyer than the light on the floor, so the
// painting's back planes part from its middle ones even where the dungeon's fog colour is dark.
uniform float haze_lift : hint_range(0.0, 1.0) = 0.0;
// Light falling on the painted floor under each fighter: centre and radii in this node's UV, unused
// when the radii are zero. Feet then meet a floor that can be seen on dark floors, on water and under
// flyers, and the light belongs to the painting instead of being a mark drawn over it.
uniform vec4 floor_pools[6];
uniform float pool_light : hint_range(0.0, 2.0) = 0.0;
// The part of the shipped picture the camera frames, as offset and size in picture UV. Ground lines
// and the walkable band are measured in this frame.
uniform vec4 frame = vec4(0.0, 0.0, 1.0, 1.0);
// Distance of every texel of the framed picture: 0 on the fighters' floor, 1 at the farthest wall or
// sky. With it (depth_planes 1) the painting parts into its own planes: each travels and sinks into
// the haze by its distance, not by its height on the screen.
uniform sampler2D depth_map : hint_default_black, filter_linear, repeat_disable;
uniform float depth_planes : hint_range(0.0, 1.0) = 0.0;
// Share of the node's readability dim given back: a little over the scenery, where names and bars
// are drawn, and most of it on the floor under the fighters.
uniform float scenery_light : hint_range(0.0, 1.0) = 0.0;
uniform float floor_light : hint_range(0.0, 1.0) = 0.0;
// Living layers, 0 under reduced motion. Cells are whole texels of the painting, as on the dungeon picker.
uniform float living : hint_range(0.0, 1.0) = 0.0;
uniform vec3 fog_color : source_color = vec3(0.55, 0.62, 0.70);
uniform vec2 fog_drift = vec2(6.0, 0.0);
uniform vec3 mote_color : source_color = vec3(1.0, 0.85, 0.6);
uniform vec2 mote_drift = vec2(0.0, -8.0);
uniform float mote_density : hint_range(0.0, 1.0) = 0.0;

const float POSTERIZE = 24.0;
varying vec4 item_color;

void vertex() {
	item_color = COLOR;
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

// Arithmetic hash: stays stable at the large cell indices that drifting motes reach.
vec3 hash3(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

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
	float source_y = UV.y <= display_ground
		? UV.y * source_ground / display_ground
		: source_ground + (UV.y - display_ground) * (1.0 - source_ground) / (1.0 - display_ground);
	float depth = UV.y < still_far ? min(1.0, (still_far - UV.y) / wall_rise)
		: -0.6 * max(0.0, UV.y - stage_near) / max(0.01, 1.0 - stage_near);
	// FightStage bounds every plane to this margin together; clamp only protects direct shader callers.
	vec2 at = vec2(0.5 + (UV.x - 0.5) / picture_width, source_y);
	float travel_limit = 0.5 * (1.0 - 1.0 / picture_width);
	float shift = clamp(camera, -travel_limit, travel_limit);
	if (UV.y < still_far && depth_planes > 0.0) {
		// The map takes over a little above the part that never moves, so that edge does not tear.
		float fade = min(1.0, max(0.0, still_far - UV.y) / 0.05);
		float rise = depth;
		// A texel shows the painting at the place whose own distance carries it here: looked up from
		// the shifted place, not this one, so a near edge keeps its outline instead of smearing.
		float x = at.x;
		for (int i = 0; i < 3; i++) {
			float mapped = texture(depth_map, frame.xy + vec2(x, at.y) * frame.zw).r * fade;
			depth = mix(rise, mapped, depth_planes);
			x = at.x - shift * depth;
		}
	}
	vec2 uv = frame.xy + vec2(at.x - shift * depth, at.y) * frame.zw;
	vec4 base = texture(TEXTURE, uv);
	vec3 rgb = base.rgb;
	vec2 cell = floor(uv / TEXTURE_PIXEL_SIZE);
	vec3 air = mix(fog_color, vec3(1.0), haze_lift);
	rgb = mix(rgb, air * (0.42 + 0.58 * max(max(rgb.r, rgb.g), rgb.b)), far_haze * max(depth, 0.0));
	if (pool_light > 0.0) {
		float pool = 0.0;
		for (int i = 0; i < 6; i++) {
			vec4 p = floor_pools[i];
			vec2 pool_distance = abs(UV - p.xy);
			if (p.z > 0.0 && pool_distance.x < p.z && pool_distance.y < abs(p.w)) {
				vec2 q = (UV - p.xy) / p.zw;
				pool = max(pool, 1.0 - smoothstep(0.0, 1.0, dot(q, q)));
			}
		}
		// Brightens what is painted there, and lifts a dark floor so there is something to brighten: the
		// darker the floor, the more of the lightened fog colour it gets, so the black contact shadow
		// under the feet always has a lit floor around it.
		if (pool > 0.0) {
			float floor_luma = dot(rgb, vec3(0.299, 0.587, 0.114));
			float lift = 0.10 + 0.30 * (1.0 - smoothstep(0.04, 0.30, floor_luma));
			rgb = rgb * (1.0 + pool_light * pool) + mix(fog_color, vec3(1.0), 0.35) * (lift * pool_light * pool);
		}
	}
	vec3 specks = vec3(0.0);
	if (living > 0.0) {
		// Haze gathers where the floor meets the scenery, so the back of the stage sinks into depth.
		float bank = 1.0 - smoothstep(0.0, 0.11, abs(UV.y - (stage_far - 0.04)));
		if (bank > 0.004) {
			vec2 near = floor((cell - fog_drift * TIME) / 4.0);
			vec2 far = floor((cell - fog_drift * TIME * 1.8 + vec2(37.0, 11.0)) / 4.0);
			float n = noise(near * vec2(0.09, 0.22)) * 0.6 + noise(far * vec2(0.21, 0.37)) * 0.4;
			float fog = floor(smoothstep(0.30, 0.80, n) * bank * living * 0.5 * POSTERIZE + 0.5) / POSTERIZE;
			rgb = mix(rgb, fog_color * (0.55 + 0.45 * max(max(rgb.r, rgb.g), rgb.b)), fog);
		}
		if (mote_density > 0.0 && UV.y < stage_near) {
			// Specks ride the air over the scenery and thin out above the fighters' floor.
			float air = (1.0 - smoothstep(stage_far, stage_near, UV.y)) * living;
			specks = mote_color * air * max(mote_layer(cell, TIME, mote_drift, 18.0, 3.0, 0.0),
				0.6 * mote_layer(cell, TIME, mote_drift * 0.55, 11.0, 2.0, 71.0));
		}
	}
	float edge = abs(UV.x - 0.5) * 2.0;
	float lit = smoothstep(stage_far - 0.16, stage_far + 0.02, UV.y) * (1.0 - 0.4 * edge * edge);
	vec3 dim = mix(item_color.rgb, vec3(1.0), mix(scenery_light, floor_light, lit));
	COLOR = vec4(rgb * dim + specks * 0.55, base.a * item_color.a);
}
