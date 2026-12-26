shader_type canvas_item;

// Full-screen dim with up to two clear rounded holes (x, y, width, height in the
// rect's local pixels; zero width disables a hole) and an optional clear route: a
// polyline of up to ROUTE_MAX points, route_radius wide on each side. The feather
// lies outside each hole so the highlighted control itself is never darkened.
const int ROUTE_MAX = 32;

uniform vec4 dim_color : source_color = vec4(0.0, 0.0, 0.0, 0.55);
uniform vec4 hole_a = vec4(0.0);
uniform vec4 hole_b = vec4(0.0);
uniform float radius = 10.0;
uniform float feather = 18.0;
uniform vec2 route[ROUTE_MAX];
uniform int route_count = 0;
uniform float route_radius = 0.0;
// The route's bounds grown by radius and feather (min x, min y, max x, max y): a pixel
// outside them skips the segment loop, so the dim costs nothing extra away from the route.
uniform vec4 route_bounds = vec4(0.0);

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

float openness(vec4 hole, vec2 p) {
	if (hole.z <= 0.0) {
		return 0.0;
	}
	vec2 half_size = hole.zw * 0.5;
	vec2 q = abs(p - (hole.xy + half_size)) - half_size + radius;
	float distance_out = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
	return 1.0 - smoothstep(0.0, feather, distance_out);
}

float route_openness(vec2 p) {
	if (route_count < 2 || p.x < route_bounds.x || p.y < route_bounds.y || p.x > route_bounds.z || p.y > route_bounds.w) {
		return 0.0;
	}
	float reach = route_radius + feather;
	float nearest = 1e9;
	for (int i = 0; i < ROUTE_MAX - 1; i++) {
		if (i + 1 >= route_count) {
			break;
		}
		vec2 a = route[i];
		vec2 b = route[i + 1];
		// Grid routes are mostly straight runs: a pixel off a run's own bounds skips its distance.
		if (p.x < min(a.x, b.x) - reach || p.x > max(a.x, b.x) + reach || p.y < min(a.y, b.y) - reach || p.y > max(a.y, b.y) + reach) {
			continue;
		}
		vec2 ab = b - a;
		float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
		nearest = min(nearest, length(p - a - ab * t));
	}
	return 1.0 - smoothstep(route_radius, route_radius + feather, nearest);
}

void fragment() {
	float open = max(max(openness(hole_a, local_pos), openness(hole_b, local_pos)), route_openness(local_pos));
	// COLOR.a carries the node's modulate, which drives the fade-in.
	COLOR = vec4(dim_color.rgb, dim_color.a * (1.0 - open) * COLOR.a);
}
