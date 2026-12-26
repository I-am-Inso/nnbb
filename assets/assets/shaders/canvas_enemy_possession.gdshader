shader_type canvas_item;
render_mode unshaded;

group_uniforms possession;
uniform int family : hint_range(0, 7) = 0;
uniform vec4 tint : source_color = vec4(0.7, 0.5, 0.4, 1.0);
uniform bool still = false;
uniform float seed = 0.0;
uniform float entry_age : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D film : hint_default_black, filter_linear, repeat_enable;
group_uniforms silhouette;
uniform bool has_body = false;
uniform sampler2D body_tex : filter_linear, repeat_disable;
uniform vec4 body_crop = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 body_projection = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 body_pixel = vec2(0.01);
group_uniforms admission;
uniform bool use_fog_mask = false;
uniform sampler2D fog_mask : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D floor_mask : hint_default_black, filter_nearest, repeat_disable;
uniform vec2 fog_grid_size = vec2(1.0);
uniform float fog_phase : hint_range(0.0, 1.0) = 1.0;
uniform vec4 world_rect = vec4(0.0);
group_uniforms;

float body_alpha(vec2 p) {
	vec2 inside = step(vec2(0.0), p) * step(p, vec2(1.0));
	return texture(body_tex, body_crop.xy + clamp(p, vec2(0.0), vec2(1.0)) * body_crop.zw).a * inside.x * inside.y;
}

void fragment() {
	float t = still ? seed : TIME + seed;
	vec2 p = body_projection.xy + UV * body_projection.zw;
	float skin = body_alpha(p);
	float age = still ? 1.0 : clamp(entry_age, 0.0, 1.0);
	// Painted soot supplies irregular edges; the actual creature is never repainted.
	vec2 drift = vec2(0.025 * sin(t), t * 0.28);
	vec4 scrap = texture(film, p * vec2(1.7, 1.3) + drift + seed * 0.13);
	float paint = scrap.a * (0.35 + scrap.r);
	// Atlas-style directional sampling grows tongues from the actual animated contour.
	float flow = p.y * 6.0 + t * 1.8;
	float tongue = pow(0.5 + 0.5 * sin(p.x * 43.0 + sin(flow) * 2.0 - t * 2.3), 3.0);
	vec2 reach = body_pixel * vec2(4.5, 5.0);
	float texture_gain = 0.65 + paint * 0.35;
	vec3 shade = tint.rgb;
	if (family == 1) {
		reach = body_pixel * vec2(5.0 + tongue * 2.0, 7.0 + tongue * 17.0);
		shade = mix(vec3(0.91, 0.19, 0.015), vec3(1.0, 0.80, 0.22), tongue);
	} else if (family == 2) {
		float crystal = floor(p.x * 31.0) * 1.7;
		reach = body_pixel * vec2(7.0, 8.0 + 6.0 * abs(sin(crystal)));
		texture_gain = 0.74 + 0.26 * sin(crystal + p.y * 31.0 + t * 0.3);
		shade = mix(tint.rgb, vec3(0.76, 0.94, 1.0), 0.45);
	} else if (family == 3) {
		float bolt = sin(floor(p.y * 32.0) * 2.7 + floor(t * 3.0));
		reach = body_pixel * vec2(5.0 + abs(bolt) * 5.0, 5.0);
		texture_gain = 0.42 + 0.58 * step(0.1, bolt);
		shade = vec3(0.64, 0.82, 1.0);
	} else if (family == 4) {
		reach = body_pixel * vec2(10.0 + 3.0 * sin(flow), -3.0 - tongue * 3.0);
		shade = mix(vec3(0.23, 0.39, 0.06), vec3(0.68, 0.88, 0.23), tongue);
	} else if (family == 5) {
		reach = body_pixel * vec2(5.0, 12.0 + pow(tongue, 2.0) * 9.0);
		shade = vec3(1.0, 0.91, 0.55);
	} else if (family == 6) {
		reach = body_pixel * vec2(7.0 + sin(flow) * 2.0, 9.0 + tongue * 7.0);
		shade = mix(vec3(0.14, 0.055, 0.22), vec3(0.63, 0.37, 0.76), texture_gain);
	} else if (family == 7) {
		reach = body_pixel * vec2(5.0 + sin(p.y * 18.0 + t) * 3.0, 7.0 + tongue * 7.0);
		texture_gain = 0.4 + 0.6 * abs(sin(p.y * 17.0 - p.x * 9.0 + t));
		shade = vec3(0.73, 0.43, 1.0);
	} else {
		texture_gain = 0.5 + 0.5 * step(0.15, sin(p.x * 33.0 + p.y * 21.0));
		shade = vec3(0.80, 0.39, 0.25);
	}
	float sway = sin(flow + p.x * 7.0) * body_pixel.x * 1.8;
	// Average two directional scales: max samples made a solid neon cutout.
	float halo = 0.0;
	for (int layer = 1; layer <= 2; layer++) {
		vec2 offset = reach * float(layer) * 0.5;
		if (family == 2) {
			// Fixed short stepped ice shelves, rather than rising flame geometry.
			vec2 facet_p = floor(p / (body_pixel * 3.0)) * body_pixel * 3.0;
			halo += (body_alpha(facet_p + vec2(offset.x, 0.0)) + body_alpha(facet_p - vec2(offset.x, 0.0))
				+ body_alpha(facet_p + vec2(0.0, offset.y * 0.85))) / 6.0;
		} else if (family == 3 || family == 7 || family == 0) {
			// Lightning branches sideways; magic curls and iron fractures stay compact.
			float jag = family == 3 ? sign(sin(floor(p.y * 32.0) * 2.7 + floor(t * 3.0))) : sin(p.y * 19.0 + t);
			halo += (body_alpha(p + vec2(offset.x, jag * body_pixel.y * 2.0))
				+ body_alpha(p - vec2(offset.x, jag * body_pixel.y * 2.0))) * 0.25;
		} else {
		halo += body_alpha(p + vec2(sway, offset.y)) * 0.25;
		halo += body_alpha(p + vec2(-offset.x * 0.7 + sway, offset.y * 0.7)) * 0.10;
		halo += body_alpha(p + vec2(offset.x * 0.7 + sway, offset.y * 0.7)) * 0.10;
		halo += (body_alpha(p + vec2(-offset.x + sway, 0.0))
			+ body_alpha(p + vec2(offset.x + sway, 0.0))) * (family == 4 ? 0.07 : 0.025);
		}
	}
	float broken = 0.5 + 0.5 * sin(p.x * 57.0 + sin(p.y * 39.0 + t * 2.1) * 2.4 - t * 1.6);
	float flecks = smoothstep(0.20, 0.80, broken * 0.72 + paint * 0.65);
	// A soft persistent midtone carries each element between sparse bright accents.
	float alpha = smoothstep(0.015, 0.50, halo) * (0.50 + flecks * 0.40) * texture_gain;
	if (family == 1) {
		// Sparse hot peaks rise from broken amber fuel; side-only samples stay faint.
		float fuel = smoothstep(0.24, 0.70, broken * 0.75 + paint * 0.55);
		alpha = smoothstep(0.04, 0.74, halo) * (0.12 + fuel * 0.80);
		if (use_fog_mask) {
			float coarse = 0.5 + 0.5 * sin(p.x * 17.0 + sin(p.y * 9.0 + t * 1.4) * 1.8 - t * 0.9);
			fuel = smoothstep(0.18, 0.75, coarse * 0.75 + paint * 0.40);
			alpha = smoothstep(0.015, 0.55, halo) * (0.35 + fuel * 0.55);
		}
		shade = mix(vec3(0.61, 0.16, 0.025), vec3(1.0, 0.52, 0.07), fuel);
		shade = mix(shade, vec3(1.0, 0.86, 0.35), tongue * fuel);
	} else if (family == 2) {
		alpha *= 0.35 + 0.65 * smoothstep(0.15, 0.55, sin(floor(p.x * 31.0) * 1.7 + p.y * 23.0));
	} else if (family == 3) {
		alpha *= 0.18 + 0.82 * smoothstep(0.35, 0.75, abs(sin(p.y * 37.0 + floor(t * 3.0))));
	} else if (family == 4) {
		alpha *= smoothstep(0.10, 0.55, p.y) * (0.70 + paint * 0.30);
	} else if (family == 5) {
		alpha *= 0.35 + 0.65 * smoothstep(0.05, 0.70, sin(p.x * 29.0 + sin(p.y * 7.0) * 0.4));
	} else if (family == 6) {
		alpha *= (0.30 + 0.70 * smoothstep(0.08, 0.55, paint)) * (0.55 + broken * 0.45);
	} else if (family == 7) {
		alpha *= 0.25 + 0.75 * smoothstep(0.15, 0.65, abs(sin(p.y * 21.0 - p.x * 13.0 + t)));
	}
	if (use_fog_mask) {
		alpha = min(alpha * 1.4, 0.85);
	}
	// Exclude even translucent skin, retaining pose, palette and hit/death feedback.
	alpha *= 1.0 - skin;
	alpha *= (0.65 + age * 0.35);
	float feather = 1.0 - smoothstep(0.80, 1.0, max(abs(UV.x - 0.5), abs(UV.y - 0.5)) * 2.0);
	if (use_fog_mask) {
		vec2 tile = floor((world_rect.xy + UV * world_rect.zw) / 72.0);
		vec4 exact = texture(fog_mask, (tile + vec2(0.25)) / fog_grid_size);
		float bounds = step(0.0, tile.x) * step(0.0, tile.y) * (1.0 - step(fog_grid_size.x, tile.x)) * (1.0 - step(fog_grid_size.y, tile.y));
		feather *= (1.0 - mix(exact.r, exact.g, fog_phase)) * (1.0 - step(0.75, exact.g)) * bounds;
		feather *= texture(floor_mask, (tile + vec2(0.5)) / fog_grid_size).r;
	}
	COLOR = vec4(shade, alpha * feather * float(has_body)) * COLOR;
}
