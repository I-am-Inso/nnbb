shader_type canvas_item;

uniform sampler2D item_mask : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D filaments : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec4 aura_color : source_color = vec4(0.36, 0.69, 1.0, 1.0);
uniform float strength : hint_range(0.0, 1.5) = 0.8;
uniform bool reduced_motion = false;
varying vec4 icon_modulate;

void vertex() {
	icon_modulate = COLOR;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	// R protects the artwork; G falls off across 32 source pixels outside its silhouette.
	vec2 field = texture(item_mask, UV).rg;
	float t = reduced_motion ? 0.0 : TIME;
	vec2 warp = vec2(sin(UV.y * 11.0 + t * 0.9), sin(UV.x * 9.0 - t * 0.8)) * 0.025;
	vec4 first = texture(filaments, UV + warp + vec2(t * 0.045, -t * 0.08));
	vec4 second = texture(filaments, vec2(1.0 - UV.y, UV.x) - warp + vec2(0.31 - t * 0.07, 0.19 + t * 0.04));
	// Cyan line coverage survives minification in green; red contains only the brightest cores.
	float wires_first = (smoothstep(0.26, 0.78, first.g) + first.g * 0.10) * first.a;
	float wires_second = (smoothstep(0.26, 0.78, second.g) + second.g * 0.10) * second.a;
	float light = max(wires_first, wires_second) * 2.4 + min(wires_first, wires_second) * 0.6;
	float hot = max(smoothstep(0.25, 0.65, first.r) * first.a, smoothstep(0.25, 0.65, second.r) * second.a);
	vec2 edge = min(UV, vec2(1.0) - UV);
	// Let strands fade before the frame, with a curved edge instead of a rectangular cut.
	vec2 feather_width = vec2(24.0 / 256.0) + warp * 0.6;
	vec2 frame_fade = smoothstep(vec2(3.0 / 256.0), feather_width, edge);
	float frame_clear = frame_fade.x * frame_fade.y;
	// The shape only gates the flowing artwork; it never defines a contour line.
	float outside = (1.0 - field.r) * smoothstep(0.0, 0.75, field.g) * frame_clear;
	float aura_alpha = clamp(light * strength, 0.0, 0.98) * outside;
	vec3 light_color = mix(aura_color.rgb, vec3(1.0), hot * 0.75);
	// Composite only exterior light over the translucent card; opaque item RGB stays intact.
	float alpha = aura_alpha + base.a * (1.0 - aura_alpha);
	vec3 rgb = (light_color * aura_alpha + base.rgb * base.a * (1.0 - aura_alpha)) / max(alpha, 0.0001);
	COLOR = vec4(rgb, alpha) * icon_modulate;
}
