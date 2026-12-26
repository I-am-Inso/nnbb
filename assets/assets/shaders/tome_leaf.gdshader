shader_type canvas_item;
// One bound sheet hinged on the book gutter (local x = 0). Tip leads root, so the sheet arcs.

uniform vec2 sheet_size = vec2(690.0, 1200.0);
uniform vec2 view_center = vec2(345.0, 600.0);
uniform float turn : hint_range(0.0, 1.0) = 0.0;
uniform float stiffness : hint_range(0.0, 1.0) = 0.0;
uniform vec4 front_region = vec4(0.0, 0.0, 1.0, 1.0);
uniform sampler2D front_texture : source_color, filter_linear, repeat_disable;
uniform sampler2D back_texture : source_color, filter_linear, repeat_disable;

varying float v_angle;
varying float v_facing;

void vertex() {
	float lift = sin(turn * PI);
	float local_turn = clamp(turn + (UV.y - 0.5) * 0.16 * lift * (1.0 - stiffness), 0.0, 1.0);
	float root = PI * mix(smoothstep(0.14, 1.0, local_turn), local_turn, stiffness);
	float tip = PI * mix(smoothstep(0.0, 0.80, local_turn), local_turn, stiffness);
	float bend = tip - root;
	float u = UV.x;
	float angle = root + bend * u;
	vec2 arc;
	if (abs(bend) < 0.001) {
		arc = vec2(cos(root), sin(root)) * u;
	} else {
		arc = vec2(sin(angle) - sin(root), cos(root) - cos(angle)) / bend;
	}
	float depth = sheet_size.x * 2.6;
	vec2 flat_point = vec2(arc.x * sheet_size.x, UV.y * sheet_size.y);
	float perspective = depth / (depth - arc.y * sheet_size.x);
	VERTEX = view_center + (flat_point - view_center) * perspective;
	v_angle = angle;
	// Sign of d(screen x)/du: which side of the sheet the reader sees.
	v_facing = cos(angle) * (depth - arc.y * sheet_size.x) + (flat_point.x - view_center.x) * sin(angle);
}

void fragment() {
	bool front = v_facing > 0.0;
	vec4 ink = front ? texture(front_texture, front_region.xy + UV * front_region.zw) : texture(back_texture, vec2(1.0 - UV.x, UV.y));
	float slope = abs(cos(v_angle));
	float shade = mix(front ? 0.30 : 0.42, 1.0, smoothstep(0.0, 0.85, slope));
	float glint = (v_angle - 0.95) * 2.4;
	float sheen = exp(-glint * glint) * 0.16 * (1.0 - stiffness * 0.4);
	float gutter = mix(1.0, smoothstep(-0.02, 0.10, UV.x), 0.45 * step(0.001, turn));
	float rim = smoothstep(0.955, 1.0, UV.x) * (1.0 - stiffness);
	vec3 lit = ink.rgb * shade * gutter + vec3(1.0, 0.72, 0.42) * sheen;
	lit += vec3(0.85, 0.42, 0.14) * rim * 0.18 * sin(turn * PI);
	COLOR = vec4(lit, mix(1.0, ink.a, stiffness) * COLOR.a);
}
