shader_type canvas_item;

group_uniforms backlight;
uniform sampler2D item_mask : hint_default_black, filter_linear, repeat_disable;
uniform vec4 light_color : source_color = vec4(1.0, 0.57, 0.16, 1.0);
uniform float strength : hint_range(0.0, 1.5) = 1.0;
uniform bool reduced_motion = false;
group_uniforms;
varying vec4 icon_modulate;

void vertex() {
	icon_modulate = COLOR;
}

// Continuous curved ribbons: animation bends their whole length instead of breaking strokes.
float ribbon(vec2 uv, float offset, float phase, float t) {
	float curve = offset + sin(uv.y * 6.2 + phase + t * 0.32) * 0.17;
	curve += sin(uv.y * 11.0 + phase * 1.6 - t * 0.21) * 0.04;
	float d = abs(uv.x - curve);
	float ribbon_body = exp(-d * d / 0.00035);
	float halo = exp(-d * d / 0.0025);
	return ribbon_body * 0.24 + halo * 0.17;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec2 field = texture(item_mask, UV).rg;
	float t = reduced_motion ? 0.0 : TIME;
	vec2 p = UV - vec2(0.5, 0.52);
	float central = exp(-dot(p * vec2(1.0, 0.85), p * vec2(1.0, 0.85)) * 7.0);
	vec2 edge = min(UV, vec2(1.0) - UV);
	float inset = min(edge.x, edge.y);
	float inside_frame = smoothstep(0.025, 0.065, inset);
	vec2 flow_uv = vec2(UV.x + UV.y * 0.16, UV.y);
	float strands = ribbon(flow_uv, 0.16, 0.3, t) + ribbon(flow_uv, 0.30, 2.1, t);
	strands += ribbon(flow_uv, 0.86, 4.0, t) + ribbon(flow_uv, 0.98, 1.3, t);
	strands *= smoothstep(0.04, 0.18, UV.y) * smoothstep(0.02, 0.16, 1.0 - UV.y);
	// The R mask protects every opaque item pixel, including the dark gemstones.
	float exterior = 1.0 - field.r;
	float rear = central * 0.20 + field.g * 0.12 + strands * inside_frame;
	vec3 background = base.rgb * mix(1.0, 0.35 + central * 0.30, inside_frame);
	background += light_color.rgb * rear * strength;
	// Gentle warm spill reaches the inner frame without hiding its engraved corners.
	float frame_spill = exp(-abs(inset - 0.045) * 65.0) * central * 0.13;
	background += light_color.rgb * frame_spill * strength;
	COLOR = vec4(mix(base.rgb, background, exterior), base.a) * icon_modulate;
}
