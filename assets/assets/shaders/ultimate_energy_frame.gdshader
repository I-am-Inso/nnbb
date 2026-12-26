shader_type canvas_item;
render_mode blend_add;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform bool ready = false;
uniform bool blocked = false;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
// Wide shop rows keep the painted contour at a constant pixel thickness.
uniform vec2 frame_size = vec2(0.0);
varying vec4 item_color;

void vertex() {
	item_color = COLOR;
}

void fragment() {
	vec2 p = UV - vec2(0.5);
	float angle = mod(atan(p.x, -p.y) + TAU, TAU) / TAU;
	float revealed = step(angle, progress);
	if (progress <= 0.0) { revealed = 0.0; }
	if (progress >= 1.0) { revealed = 1.0; }
	// Animate the generated filaments without rotating the square away from its button.
	vec2 drift = vec2(sin(angle * TAU * 7.0 - TIME * 2.2), cos(angle * TAU * 9.0 + TIME * 1.7)) * 0.0018;
	vec2 frame_uv = UV;
	if (frame_size.x > 0.0 && frame_size.y > 0.0) {
		vec2 margin = min(vec2(24.0) / frame_size, vec2(0.45));
		frame_uv = mix(vec2(0.2), vec2(0.8), (UV - margin) / (vec2(1.0) - 2.0 * margin));
		frame_uv = mix(frame_uv, UV / margin * 0.2, lessThan(UV, margin));
		frame_uv = mix(frame_uv, vec2(1.0) - (vec2(1.0) - UV) / margin * 0.2, greaterThan(UV, vec2(1.0) - margin));
	}
	vec4 threads = texture(TEXTURE, frame_uv + drift);
	float flow = 0.76 + 0.18 * sin(angle * TAU * 5.0 - TIME * 3.1) + 0.06 * sin(angle * TAU * 19.0 + TIME * 5.0);
	float head = exp(-pow((progress - angle) / 0.022, 2.0)) * (ready ? 0.0 : 1.0);
	float breath = ready ? 0.87 + 0.13 * sin(TIME * 2.8) : 0.72;
	float strength = (breath * flow + head * 0.9 + flash * 1.7) * (blocked ? 0.24 : 1.0);
	vec3 gold = mix(threads.rgb, vec3(1.0, 0.94, 0.73), clamp(head * 0.35 + flash * 0.65, 0.0, 1.0));
	COLOR = vec4(gold * strength, threads.a * revealed) * (frame_size.x > 0.0 ? item_color : COLOR);
}
