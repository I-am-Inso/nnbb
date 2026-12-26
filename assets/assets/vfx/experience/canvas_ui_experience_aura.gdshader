shader_type canvas_item;
render_mode unshaded, blend_add;

group_uniforms animation;
uniform float clock = 0.0;
uniform float strength : hint_range(0.0, 2.0) = 1.0;
uniform float fill_ratio : hint_range(0.0, 1.0) = 0.5;
uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform bool reduced_motion = false;
uniform bool reduced_flashes = false;
group_uniforms shape;
uniform float aspect_ratio : hint_range(1.0, 50.0) = 12.0;
uniform vec4 energy_color : source_color = vec4(1.0, 0.62, 0.20, 1.0);
group_uniforms;

varying vec4 effect_modulate;

void vertex() {
	effect_modulate = COLOR;
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * aspect_ratio, UV.y - 0.5);
	// Rounded horizontal capsule leaves room for a halo within the padded quad.
	float half_length = max(0.1, aspect_ratio * 0.45 - 0.06);
	float d = length(vec2(max(abs(p.x) - half_length, 0.0), p.y));
	float halo = exp(-d * 10.0);
	float rim = exp(-pow((d - 0.055) * 80.0, 2.0));
	float t = reduced_motion ? 0.0 : clock;
	// A shallow light undulation gains speed without switching the bar off.
	float pulse = reduced_motion ? 1.0 : 0.95 + 0.05 * sin(t * (2.0 + charge * 5.0));
	float front_x = mix(-half_length, half_length, fill_ratio);
	float front = exp(-pow((p.x - front_x) * 2.7, 2.0) - p.y * p.y * 24.0);
	float fibers = 0.5 + 0.5 * sin(p.x * 1.7 + sin(p.y * 9.0 - t * 0.7) - t * 1.1);
	fibers *= exp(-abs(p.y) * 15.0) * (0.025 + charge * 0.055);
	// Strain: hairline cracks run along the overheated bar and flicker with the charge.
	float crack_path = sin(p.x * 11.0 + sin(p.x * 2.7 + t * 2.3) * 2.2) * sin(p.y * 46.0 + p.x * 6.0 - t * 1.7);
	float cracks = smoothstep(0.90, 1.0, crack_path) * step(d, 0.04) * charge * charge;
	float light = (halo * (0.13 + charge * 0.42) + rim * charge * 0.30 + front * 0.48 + fibers + cracks * 0.9) * pulse;
	vec2 edge = min(UV, vec2(1.0) - UV);
	float feather = smoothstep(0.0, 0.045, edge.x) * smoothstep(0.0, 0.14, edge.y);
	vec3 color = mix(energy_color.rgb, vec3(1.0, 0.94, 0.80), clamp(front * 0.55 + rim * charge * 0.30 + cracks, 0.0, 0.9));
	float gain = strength * (reduced_flashes ? 0.55 : 1.0);
	COLOR = vec4(color, clamp(light, 0.0, 1.0) * feather * gain * energy_color.a) * effect_modulate;
}
