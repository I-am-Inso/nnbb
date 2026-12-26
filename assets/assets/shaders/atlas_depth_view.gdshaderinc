// The Atlas panorama as planes. map_depth holds every world point's distance, 0 nearest (the slope at
// the bottom edge) to 1 farthest (the cave's back gap); content/ui/atlas_of_scars/map_depth.png from
// production/scene_depth_20261208/depth_scenes.py. A plane at distance d is drawn (1 + spread * n)
// times as wide as the pivot plane around the view's centre, n = pivot - d: as the camera pans, near
// rock outruns the hosts and the far gap lags behind them. At the view's centre every plane is drawn
// where the labels and taps expect it.
uniform sampler2D map_depth : hint_default_white, filter_linear, repeat_disable;
uniform vec2 world_size = vec2(15872.0, 1536.0);
// Map pixels per world pixel, the camera centre in world x and half the view width in map pixels.
uniform float view_scale = 1.0;
uniform float view_center = 0.0;
uniform float view_half = 360.0;
// The spread turns around one fixed distance for the whole panorama: a pivot that changed with the
// selected host rescaled every plane while the camera glided (the view swelled and shrank).
uniform float depth_pivot : hint_range(0.0, 1.0) = 0.75;
uniform float depth_spread = 0.0;
// Resting sway: each plane shifts sway * n view pixels.
uniform float depth_sway = 0.0;
// Nearer than the pivot travels this many times further per unit of distance, as near things do.
uniform float near_gain = 2.2;

float atlas_nearness(float d) {
	float n = depth_pivot - d;
	return n > 0.0 ? n * near_gain : n;
}

// The world x a view pixel shows on its own plane, and that plane's distance. Looked up from the place
// the plane carries here, twice (each step is a dependent texture read), so a near edge keeps its
// outline over the far plane.
vec2 atlas_world_x(float view_x, float world_y) {
	float wx = view_center + (view_x - view_half) / view_scale;
	float d = depth_pivot;
	for (int i = 0; i < 2; i++) {
		d = texture(map_depth, vec2(wx, world_y) / world_size).r;
		float n = atlas_nearness(d);
		wx = view_center + (view_x - view_half - depth_sway * n) / (view_scale * (1.0 + depth_spread * n));
	}
	return vec2(wx, d);
}

// The world x of a free plane at a fixed distance (airborne motes).
float atlas_plane_x(float view_x, float d) {
	float n = atlas_nearness(d);
	return view_center + (view_x - view_half - depth_sway * n) / (view_scale * (1.0 + depth_spread * n));
}
