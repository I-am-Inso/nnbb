shader_type canvas_item;

uniform float radius_uv : hint_range(0.0, 0.5) = 0.15;

void fragment() {
	vec2 fc = min(UV, 1.0 - UV);
	if (fc.x < radius_uv && fc.y < radius_uv) {
		float d = length(vec2(radius_uv) - fc);
		COLOR.a *= 1.0 - smoothstep(radius_uv - 0.008, radius_uv, d);
	}
}
