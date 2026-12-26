shader_type canvas_item;
render_mode unshaded;
#include "res://assets/shaders/dungeon_fog_sampling.gdshaderinc"

uniform sampler2D mask_tex : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform vec2 grid_size = vec2(1.0);
uniform float transition_phase : hint_range(0.0, 1.0) = 1.0;
uniform vec4 fog_tint : source_color = vec4(0.002, 0.002, 0.003, 1.0);
// The mask retains hard object/secret permissions; terrain stays faintly readable.
uniform float unseen_opacity : hint_range(0.0, 1.0) = 0.90;
uniform bool conceal_unseen_plate = false;
uniform vec2 mouth_tile = vec2(-1.0);
uniform float mouth_alpha : hint_range(0.0, 1.0) = 0.0;
uniform bool mouth_active = false;

varying vec2 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 tile = clamp(floor(UV * grid_size), vec2(0.0), grid_size - vec2(1.0));
	// A continuous terrain field; object admission still uses the exact LOS mask.
	vec4 feather = sample_dungeon_fog(mask_tex, UV, grid_size);
	float alpha = mix(feather.r, feather.g, transition_phase);
	float edge_alpha = mix(feather.b, feather.a, transition_phase);
	bool opening_mouth = mouth_active && all(equal(tile, mouth_tile));
	if (opening_mouth) {
		// Preserve the displayed cached contour, including its concealed edge.
		alpha = max(mouth_alpha, edge_alpha);
	}
	float noise = texture(noise_tex, world_position / vec2(900.0, 460.0)).r;
	alpha = clamp(alpha, 0.0, 1.0);
	vec3 charcoal = max(fog_tint.rgb + vec3((noise - 0.5) * 0.002), vec3(0.0));
	float opacity = alpha * unseen_opacity;
	if (conceal_unseen_plate && !opening_mouth) {
		// Exact target G marks hard unseen tiles, independent of feather or fade.
		float tile_target = texture(mask_tex, (tile + vec2(0.5)) / grid_size).g;
		if (tile_target >= 0.999) {
			opacity = 1.0;
		} else {
			// Round the hard boundary inward without revealing unseen plate art.
			float inward_edge = texture(mask_tex, UV).a;
			opacity = mix(opacity, 1.0, smoothstep(0.60, 0.80, inward_edge));
		}
	}
	COLOR = vec4(charcoal, opacity);
}
