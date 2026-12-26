shader_type canvas_item;
render_mode unshaded;

uniform vec2 host_positions[22];
uniform float cleared_hosts = 0.0;
uniform vec2 visible_world_size = vec2(720.0, 1024.0);
uniform float world_left = 0.0;
uniform vec2 selected_position = vec2(-1000.0);
uniform bool animate_fog = true;

void fragment() {
	vec2 world = vec2(world_left, 0.0) + UV * visible_world_size;
	float revealed = 0.0;
	float destination = 0.0;
	for (int i = 0; i < 22; i++) {
		if (abs(world.x - host_positions[i].x) > 540.0) {
			continue;
		}
		float amount = clamp(cleared_hosts - float(i), 0.0, 1.0);
		vec2 radius = vec2(540.0, 530.0) * max(amount, 0.001);
		float distance_to_host = length((world - host_positions[i]) / radius);
		revealed = max(revealed, (1.0 - smoothstep(0.48, 1.0, distance_to_host)) * amount);
		float destination_weight = clamp(1.0 - abs(float(i) - cleared_hosts), 0.0, 1.0);
		if (destination_weight > 0.0) {
			float aperture = 1.0 - smoothstep(0.3, 1.0, length((world - host_positions[i]) / vec2(340.0, 390.0)));
			destination = max(destination, aperture * destination_weight);
		}
	}
	float clock = animate_fog ? TIME : 0.0;
	vec2 drift = world * vec2(0.009, 0.014) + vec2(clock * 0.045, -clock * 0.025);
	float cloud = 0.5 + 0.25 * sin(drift.x + sin(drift.y * 0.7)) + 0.25 * sin(drift.y + sin(drift.x * 0.6));
	float alpha = mix(0.27, 0.53, cloud) * (1.0 - revealed) * (1.0 - destination);
	vec3 fog_color = mix(vec3(0.025, 0.035, 0.048), vec3(0.16, 0.18, 0.20), cloud);
	// A soft ground light marks the selected entrance without a ring or recoloring its building.
	vec2 accent = (world - selected_position - vec2(0.0, 28.0)) / vec2(105.0, 19.0);
	float glow = exp(-dot(accent, accent) * 2.0) * 0.38;
	float combined = alpha + glow * (1.0 - alpha);
	vec3 color = (fog_color * alpha + vec3(0.96, 0.69, 0.30) * glow * (1.0 - alpha)) / max(combined, 0.001);
	COLOR = vec4(color, combined);
}
