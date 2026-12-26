shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform vec2 viewport_size = vec2(720.0, 1280.0);
uniform vec4 slot_rect = vec4(50.0, 220.0, 620.0, 140.0);
uniform float local_time = 0.0;
uniform float charge = 0.0;
uniform float consumption = 0.0;
uniform float fracture = 0.0;
uniform bool outward = false;
uniform bool quiet = false;
uniform sampler2D energy_texture : source_color, hint_default_black, filter_linear, repeat_disable;
uniform bool use_energy_texture = false;
uniform sampler2D filament_texture : source_color, hint_default_black, filter_linear, repeat_disable;
uniform bool use_filament_texture = false;

float noise_field(vec2 p) {
	vec2 c = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(c, vec2(127.1, 311.7)), dot(c + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(c + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(c + vec2(1.0), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

float turbulence(vec2 p) {
	return noise_field(p) * 0.55 + noise_field(p * 2.03 + 17.7) * 0.30 + noise_field(p * 4.17 - 9.3) * 0.15;
}

vec4 front_material(float depth, float along, float footprint, float drift) {
	float segment = fract(along / (footprint * 1.5) - drift);
	vec2 uv = vec2(clamp(0.45 + depth / footprint, 0.002, 0.998), segment);
	vec4 a = texture(energy_texture, uv);
	vec4 b = texture(energy_texture, vec2(uv.x, fract(segment + 0.5)));
	float seam = smoothstep(0.0, 0.14, segment) * (1.0 - smoothstep(0.86, 1.0, segment));
	return mix(b, a, seam);
}

vec2 frame_point(float fraction) {
	float perimeter = 2.0 * (slot_rect.z + slot_rect.w);
	float along = fraction * perimeter;
	if (along < slot_rect.z) {
		return slot_rect.xy + vec2(along, 0.0);
	}
	if (along < slot_rect.z + slot_rect.w) {
		return slot_rect.xy + vec2(slot_rect.z, along - slot_rect.z);
	}
	if (along < slot_rect.z * 2.0 + slot_rect.w) {
		return slot_rect.xy + slot_rect.zw - vec2(along - slot_rect.z - slot_rect.w, 0.0);
	}
	return slot_rect.xy + vec2(0.0, perimeter - along);
}

void fragment() {
	float t = quiet ? 0.0 : local_time;
	vec2 p = UV * viewport_size;
	vec2 center = slot_rect.xy + slot_rect.zw * 0.5;
	vec2 q = abs(p - center) - slot_rect.zw * 0.5;
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
	vec2 local = p - center;
	vec2 half_size = slot_rect.zw * 0.5;
	float perimeter_distance = 0.0;
	if (abs(local.x) / half_size.x > abs(local.y) / half_size.y) {
		perimeter_distance = local.x > 0.0 ? slot_rect.z + local.y + half_size.y : 2.0 * slot_rect.z + slot_rect.w + half_size.y - local.y;
	} else {
		perimeter_distance = local.y < 0.0 ? local.x + half_size.x : slot_rect.z + slot_rect.w + half_size.x - local.x;
	}
	vec2 flow = p / 125.0 + vec2(t * 0.13, -t * 0.19);
	float mist = turbulence(flow);
	float curl = turbulence(flow * 1.65 + vec2(mist * 3.1, t * 0.09));
	float warp = (mist - 0.5) * (22.0 + charge * 26.0);
	float filaments = 0.0;
	float tendrils = 0.0;
	float material_density = 0.0;
	float perimeter = 2.0 * (slot_rect.z + slot_rect.w);
	float travelling = fract(perimeter_distance / perimeter - t * 158.0 / perimeter);
	float packet_a = min(abs(travelling - 0.16), 1.0 - abs(travelling - 0.16)) * perimeter;
	float packet_b = min(abs(travelling - 0.63), 1.0 - abs(travelling - 0.63)) * perimeter;
	// Two unequal light pockets move through the fibers; unlit lengths stay charcoal.
	float grazing = exp(-packet_a * packet_a / 9200.0) + 0.65 * exp(-packet_b * packet_b / 4200.0);
	if (use_filament_texture) {
		// The painted alpha supplies torn fibers; there are no procedural contour bands.
		for (int i = 0; i < 2; i++) {
			float layer = float(i);
			float footprint = 330.0 + layer * 190.0;
			float segment = fract(perimeter_distance / footprint - t * (0.10 - layer * 0.027) + layer * 0.37);
			vec2 filament_uv = vec2(segment, 0.5 + (d - 8.0 - layer * 13.0 + warp * 0.22) / (footprint / 1.5));
			filament_uv += vec2(curl - 0.5, mist - 0.5) * (quiet ? 0.0 : 0.018);
			vec4 painted = texture(filament_texture, clamp(filament_uv, vec2(0.002), vec2(0.998)));
			vec4 wrapped = texture(filament_texture, vec2(fract(segment + 0.5), clamp(filament_uv.y, 0.002, 0.998)));
			painted = mix(wrapped, painted, smoothstep(0.0, 0.16, segment) * (1.0 - smoothstep(0.84, 1.0, segment)));
			float alpha = smoothstep(0.12, 0.72, painted.a) * painted.a;
			float luminance = dot(painted.rgb, vec3(0.299, 0.587, 0.114));
			float attachment = smoothstep(-9.0, 2.0, d) * exp(-max(d - 18.0, 0.0) * 0.028);
			float fiber = alpha * smoothstep(0.10, 0.48, luminance) * attachment;
			material_density += alpha * attachment * (0.62 - layer * 0.20);
			filaments += fiber * (0.38 + grazing * 2.4) * (1.30 - layer * 0.46);
			tendrils += fiber * smoothstep(12.0, 42.0, d) * 0.45;
		}
	} else {
		float broken = smoothstep(0.72, 0.94, turbulence(vec2(perimeter_distance * 0.06 - t * 0.3, d * 0.15)));
		filaments = exp(-abs(d + warp * 0.3) * 0.4) * broken * 0.10;
	}
	float pulse = quiet ? 0.65 : 0.76 + sin(t * 2.4) * 0.16 + sin(t * 4.1) * 0.08;
	float pins = pow(max(0.0, sin(perimeter_distance * 0.041 - t * 1.3)), 28.0) * pow(noise_field(vec2(perimeter_distance * 0.13, 3.7)), 8.0);
	float rim_charge = smoothstep(0.20, 1.15, local_time) * (0.55 + charge * 0.45);
	float light = (filaments + pins * material_density * 0.55) * rim_charge * pulse * (1.0 - fracture);
	float ink = exp(-abs(d + warp) * 0.018) * (0.12 + curl * 0.20) * charge + material_density * 0.65 * rim_charge;
	// Two depth-separated painted sheets carry folds and fraying with the advancing front.
	vec2 far_corner = max(center, viewport_size - center);
	float reach = length(max(far_corner - half_size, vec2(0.0)));
	float frontier = consumption * (reach + 230.0) - 55.0;
	float front_depth = d - frontier + warp * 0.7;
	float flood = (1.0 - smoothstep(-190.0, -125.0, front_depth)) * step(0.001, consumption);
	vec3 painted_front = vec3(0.009, 0.011, 0.014);
	float front_fibers = 0.0;
	if (use_energy_texture) {
		for (int i = 0; i < 2; i++) {
			float layer = float(i);
			vec4 sheet = front_material(front_depth + layer * 48.0 + (curl - 0.5) * 35.0, perimeter_distance + layer * 173.0 + mist * 53.0, 310.0 + layer * 190.0, t * (0.12 - layer * 0.036));
			float density = smoothstep(0.06, 0.82, sheet.a) * sheet.a;
			float fringe = (1.0 - smoothstep(65.0, 250.0, front_depth)) * step(0.001, consumption);
			flood = max(flood, density * fringe * (0.98 - layer * 0.12));
			painted_front += sheet.rgb * sheet.a * (0.45 - layer * 0.15) * fringe;
			front_fibers += dot(sheet.rgb, vec3(0.299, 0.587, 0.114)) * density * exp(-abs(front_depth - 12.0) * 0.009) * fringe;
		}
	}
	float inside = 1.0 - smoothstep(-8.0, 1.0, d);
	float pressure_fill = 0.0;
	float pressure_light = 0.0;
	float frame_stress = 0.0;
	vec3 interior_rgb = vec3(0.0);
	if (outward) {
		float fill_travel = smoothstep(0.25, 1.45, local_time);
		float interior_depth = abs(local.x) / half_size.x * 0.35 + abs(local.y) / half_size.y * 0.65;
		pressure_fill = smoothstep(-0.15, 0.35, fill_travel * 1.45 - interior_depth) * inside;
		flood = max(flood, pressure_fill);
		// Follow the plate's diagonal frayed ridge, rather than sampling its empty left margin.
		float roll = fract(local.x / slot_rect.z * 1.15 - t * (0.18 + charge * 0.12));
		float cross_fold = local.y / slot_rect.w + (mist - 0.5) * 0.24;
		vec2 fold_uv = vec2(0.18 + roll * 0.48 + cross_fold * 0.22, 0.10 + roll * 0.78);
		vec4 fold_a = texture(energy_texture, fold_uv);
		float other_roll = fract(roll + 0.5);
		vec4 fold_b = texture(energy_texture, vec2(0.18 + other_roll * 0.48 + cross_fold * 0.22, 0.10 + other_roll * 0.78));
		vec4 fold = mix(fold_b, fold_a, smoothstep(0.0, 0.16, roll) * (1.0 - smoothstep(0.84, 1.0, roll)));
		float fold_edge = smoothstep(0.07, 0.38, dot(fold.rgb, vec3(0.299, 0.587, 0.114))) * smoothstep(0.18, 0.75, fold.a);
		float eddy = smoothstep(0.36, 0.74, curl);
		interior_rgb = vec3(0.34, 0.31, 0.37) * fold_edge * (0.18 + eddy * 0.65) * pressure_fill * (1.0 - fracture);
		// Each sheet approaches a different break site, strikes, then rolls back into the interior.
		if (local_time < 4.0 && d < 52.0) {
			for (int i = 0; i < 3; i++) {
				float hit = i == 0 ? 1.55 : (i == 1 ? 2.55 : 3.4);
				float site = i == 0 ? 0.14 : (i == 1 ? 0.46 : 0.71);
				vec2 origin_uv = i == 0 ? vec2(0.82, 0.72) : (i == 1 ? vec2(0.16, 0.28) : vec2(0.32, 0.18));
				vec2 origin = slot_rect.xy + slot_rect.zw * origin_uv;
				vec2 target = frame_point(site);
				vec2 direction = normalize(target - origin);
				float travel = clamp((local_time - hit + 0.90) / 0.90, 0.0, 1.0);
				vec2 crest = mix(origin, target, travel);
				vec2 relative = p - crest;
				float depth = dot(relative, direction);
				float tangent = dot(relative, vec2(-direction.y, direction.x));
				float breadth = 76.0 + float(i) * 26.0;
				float aperture = exp(-tangent * tangent / (breadth * breadth));
				float approach = smoothstep(hit - 0.90, hit - 0.66, local_time) * (1.0 - smoothstep(hit + 0.06, hit + 0.36, local_time));
				// A bowed, torn pressure lip crosses the short card, then recoils from the frame.
				float rolled_depth = depth + tangent * tangent / (breadth * 2.8) + (curl - 0.5) * 28.0;
				rolled_depth += max(local_time - hit, 0.0) * 90.0;
				vec4 wave = front_material(rolled_depth * 0.8, tangent + float(i) * 153.0, 200.0, t * 0.27);
				float fibers = smoothstep(0.06, 0.42, dot(wave.rgb, vec3(0.299, 0.587, 0.114))) * wave.a;
				float crest_shape = exp(-abs(rolled_depth) * 0.045) * aperture;
				pressure_light += crest_shape * approach * (0.24 + fibers * 1.25 + fold_edge * 0.40) * inside * (quiet ? 0.0 : 1.0) * (0.85 + float(i) * 0.30);
				float age = max(local_time - hit, 0.0);
				float impact = step(hit, local_time) * exp(-age * 6.0);
				frame_stress += impact * exp(-length(p - target) / (28.0 + float(i) * 10.0)) * (0.70 + material_density) * (quiet ? 0.1 : 1.0);
			}
		}
	} else {
		// Exterior reaches the corners before rupture; the fixed card is consumed only afterward.
		float intake = -fracture * min(half_size.x, half_size.y) * 1.6;
		flood *= smoothstep(intake - 4.0, intake + 8.0, d + warp * fracture * 0.6);
	}
	vec3 rgb = vec3(0.006, 0.008, 0.010) + painted_front * flood + interior_rgb;
	rgb += vec3(0.48, 0.43, 0.52) * pressure_light;
	rgb += vec3(0.39, 0.32, 0.22) * frame_stress;
	rgb += vec3(0.14, 0.15, 0.17) * front_fibers * (1.0 - fracture * 0.7);
	rgb += vec3(0.58, 0.51, 0.64) * light;
	rgb += vec3(0.46, 0.34, 0.18) * light * light * 0.24;
	rgb += vec3(0.26, 0.19, 0.11) * pins * material_density * rim_charge * (1.0 - fracture) * 0.45;
	rgb += vec3(0.15, 0.19, 0.18) * tendrils * charge * (1.0 - fracture) * 0.30;
	float opacity = clamp(max(ink, flood * 0.99) + light * 0.65 + tendrils * charge * 0.23 + pressure_light * 0.7 + frame_stress * 0.4, 0.0, 1.0);
	COLOR = vec4(rgb, opacity);
}
