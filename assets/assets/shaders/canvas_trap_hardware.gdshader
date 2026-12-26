shader_type canvas_item;
render_mode blend_mix;
#include "res://assets/shaders/dungeon_fog_sampling.gdshaderinc"

group_uniforms mechanism;
uniform vec2 repeats = vec2(1.0);
uniform float rotation_angle = 0.0;
uniform bool rotate_disc = false;
uniform float extension : hint_range(0.0, 1.0) = 1.0;
uniform bool spike_states = false;
uniform bool plate_wear = false;
uniform vec4 state_tint : source_color = vec4(1.0);
uniform vec4 art_rect = vec4(0.0, 0.0, 1.0, 1.0);
// Fraction of the quad (front end) painted by the ram head; the rest repeats the uniform shaft.
uniform float ram_head : hint_range(0.0, 1.0) = 0.0;
uniform float ram_tiles = 1.0;
// A lowered blade shows only the strip inside its floor slot.
uniform float sink : hint_range(0.0, 1.0) = 0.0;
uniform bool sink_vertical = false;
// Impact dust is thrown up over the struck wall, so it alone ignores the floor clip.
uniform bool floor_clip = true;
uniform vec4 world_rect = vec4(0.0, 0.0, 72.0, 72.0);
uniform sampler2D floor_mask : hint_default_black, filter_nearest, repeat_disable;
uniform sampler2D fog_mask : hint_default_black, filter_linear, repeat_disable;
uniform vec2 grid_size = vec2(1.0);
uniform float fog_phase = 1.0;
group_uniforms;

varying vec2 world_position;
varying vec4 vertex_tint;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	vertex_tint = COLOR;
}

void fragment() {
	vec2 tile = floor(world_position / 72.0);
	if (floor_clip) {
		if (any(lessThan(tile, vec2(0.0))) || any(greaterThanEqual(tile, grid_size))) discard;
		if (texture(floor_mask, (tile + vec2(0.5)) / grid_size).r < 0.5) discard;
	}
	vec2 uv = fract(UV * repeats);
	vec2 p = uv - vec2(0.5);
	if (sink > 0.0 && (sink_vertical ? abs(p.x) : abs(p.y)) > mix(0.5, 0.07, sink)) discard;
	vec4 paint;
	// The blade turns around its fixed brass hub; wall-mounted hardware keeps its complete silhouette.
	if (rotation_angle != 0.0 && (!rotate_disc || length(p) > 0.143)) {
		float c = cos(rotation_angle);
		float s = sin(rotation_angle);
		uv = mat2(vec2(c, -s), vec2(s, c)) * p + vec2(0.5);
	}
	// trap_piston_ram: art u 0.10-0.226 is a uniform cylinder (v 0.374-0.637); u 0.40-1.0 the bracket
	// and head block. The cylinder is widened to ~44% of the head so the ram does not read as a pole.
	// The block (art u 0.65-0.98) is sampled transposed so its straps band across the ram, parallel to
	// the striking face, instead of running along the stroke like column fluting.
	float ram_block = 0.0;
	float ram_face = 0.0;
	if (ram_head > 0.0) {
		float head_start = 1.0 - ram_head;
		if (uv.x >= head_start) {
			uv.x = 0.40 + (uv.x - head_start) / ram_head * 0.60;
			ram_block = smoothstep(0.60, 0.66, uv.x);
			if (uv.x >= 0.65) {
				float block = (uv.x - 0.65) / 0.35;
				ram_face = smoothstep(0.90, 0.99, block);
				uv = vec2(0.65 + uv.y * 0.33, 0.015 + block * 0.97);
			}
		} else {
			uv.x = 0.10 + fract(uv.x / max(head_start, 0.0001) * ram_tiles) * 0.126;
			uv.y = 0.5055 + (uv.y - 0.5) * 0.6;
		}
	}
	uv = art_rect.xy + uv * art_rect.zw;
	if (spike_states) {
		// Three registered ImageGen poses keep the four-socket base still as the steel rises.
		float pose = extension * 2.0;
		float first = min(floor(pose), 2.0);
		vec4 low = texture(TEXTURE, vec2((uv.x + first) / 3.0, uv.y));
		vec4 high = texture(TEXTURE, vec2((uv.x + min(first + 1.0, 2.0)) / 3.0, uv.y));
		vec4 blended = mix(vec4(low.rgb * low.a, low.a), vec4(high.rgb * high.a, high.a), fract(pose));
		blended.rgb /= max(blended.a, 0.001);
		paint = blended;
	} else {
		paint = texture(TEXTURE, uv);
	}
	// Transparent authored margins contribute nothing, including under canvas lights.
	if (paint.a * state_tint.a * vertex_tint.a == 0.0) discard;
	if (ram_block > 0.0) {
		// Flatten the strap relief so rotated straps never read as prongs; the striking face catches light.
		paint.rgb = mix(paint.rgb, vec3(0.30) + (paint.rgb - vec3(0.30)) * 0.75, ram_block);
		paint.rgb *= 1.0 + ram_face * 0.30;
	}
	// Black contact shadows retain their alpha; fog and material lighting only change RGB.
	if (all(equal(state_tint.rgb, vec3(0.0)))) {
		COLOR = paint * state_tint * vertex_tint;
	} else {
		vec4 fog = sample_dungeon_fog(fog_mask, world_position / (72.0 * grid_size), grid_size);
		float sight_gain = 1.0 - clamp(mix(fog.r, fog.g, fog_phase), 0.0, 1.0) * 0.90;
		// Lift authored worn edges and retain deep soot; multiplication leaves black contact shadows black.
		float luminance = dot(paint.rgb, vec3(0.2126, 0.7152, 0.0722));
		float worn_edge = smoothstep(0.18, 0.62, luminance);
		float recess = 1.0 - smoothstep(0.035, 0.25, luminance);
		float daylight = clamp(0.5 - p.x * 0.42 - p.y * 0.58, 0.0, 1.0);
		vec3 material_light = mix(vec3(0.89, 0.90, 0.91), vec3(1.04, 1.0, 0.93), daylight);
		paint.rgb *= material_light * (1.0 - recess * 0.13 + worn_edge * 0.10);
		if (plate_wear) {
			vec2 plate = floor(UV * repeats);
			float wear = fract(sin(dot(plate + floor(world_rect.xy / 72.0), vec2(12.9898, 78.233))) * 43758.5453);
			paint.rgb *= mix(vec3(0.76, 0.79, 0.76), vec3(1.0, 0.96, 0.86), wear);
		}
		if (rotate_disc) {
			// Only the moving steel catches the narrow reflection; the registered brass hub stays still.
			float steel = smoothstep(0.16, 0.20, length(p));
			float reflection = pow(max(0.0, cos((p.x - p.y) * 7.0 + rotation_angle * 2.0)), 12.0);
			paint.rgb *= 1.0 + steel * worn_edge * reflection * 0.38;
		}
		paint.rgb *= sight_gain * (1.0 - sink * 0.5);
		COLOR = paint * state_tint * vertex_tint;
	}
}
