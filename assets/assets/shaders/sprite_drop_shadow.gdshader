shader_type canvas_item;
// Black alpha darkens the floor and lets formation/summon opacity fade the shadow.
render_mode blend_mix;

uniform float squash : hint_range(1.0, 6.0) = 1.45;
// `darken` = how much to darken at shadow center (0=full black, 1=no change).
uniform float darken : hint_range(0.0, 1.0) = 0.05;
uniform float radius : hint_range(0.05, 0.6) = 0.50;
uniform float feather : hint_range(0.0, 0.5) = 0.38;
uniform bool paired_contacts = false;
uniform vec4 contact_centers = vec4(0.5);
uniform vec2 contact_radius = vec2(0.1);

void fragment() {
	vec2 d = (UV - vec2(0.5)) * vec2(1.0, squash);
	float r = length(d);
	// shadow_factor 0..1: 0 at center (max darken), 1 at edge (no change).
	float shadow_factor = smoothstep(radius - feather, radius, r);
	float coverage = 1.0 - shadow_factor;
	if (paired_contacts) {
		vec2 near_delta = (UV - contact_centers.xy) / contact_radius;
		vec2 far_delta = (UV - contact_centers.zw) / contact_radius;
		float contacts = max(1.0 - smoothstep(0.22, 1.0, length(near_delta)),
			1.0 - smoothstep(0.22, 1.0, length(far_delta)));
		vec2 sole_span = contact_centers.zw - contact_centers.xy;
		float sole_distance = length(sole_span);
		vec2 cast_axis = sole_distance > 0.0001 ? sole_span / sole_distance : vec2(1.0, 0.0);
		vec2 cast_radius = vec2(max(sole_distance * 0.65,
			contact_radius.x * 1.8), contact_radius.y * 1.6);
		// Follow the sole slope so the bridge joins both contacts without a detached baseline.
		vec2 cast_offset = UV - (contact_centers.xy + contact_centers.zw) * 0.5;
		vec2 cast_delta = vec2(dot(cast_offset, cast_axis),
			dot(cast_offset, vec2(-cast_axis.y, cast_axis.x))) / cast_radius;
		float cast = 1.0 - smoothstep(0.0, 1.0, length(cast_delta));
		coverage = max(contacts * 0.88, cast * 0.51);
	}
	COLOR = vec4(vec3(0.0), (1.0 - darken) * coverage * COLOR.a);
}
