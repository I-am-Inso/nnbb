shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform bool silenced = false;
uniform bool draw_frame = true;
uniform bool expiring = false;
uniform vec4 icon_region = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 frame_color : source_color = vec4(1.0, 0.79, 0.37, 1.0);
varying vec4 icon_modulate;

void vertex() {
	icon_modulate = COLOR;
}

void fragment() {
	vec4 source = texture(TEXTURE, UV) * COLOR;
	vec2 p = (UV - icon_region.xy) / icon_region.zw - vec2(0.5);
	float angle = mod(atan(p.x, -p.y) + TAU, TAU) / TAU;
	float ready = step(angle, progress);
	if (expiring) { ready = step(1.0 - progress, angle); }
	if (progress <= 0.0) { ready = 0.0; }
	if (progress >= 1.0) { ready = 1.0; }
	float grey = dot(source.rgb, vec3(0.299, 0.587, 0.114)) * (silenced ? 0.78 : 0.35);
	vec4 icon = vec4(mix(vec3(grey), source.rgb, silenced ? 0.30 : ready), source.a);
	float edge = 0.5 - max(abs(p.x), abs(p.y));
	float frame = (draw_frame ? ready : 0.0) * step(edge, 2.5 / 40.0);
	// The frame covers transparent texels but still fades with the enemy row.
	COLOR = mix(icon, frame_color * icon_modulate, frame);
}
