// Cut wall cells (DungeonDepthPass.shape_texture): RGBA8 per cell, R the corner
// shown as floor (CUT_*: 1 NW, 2 NE, 3 SW, 4 SE; x = 1 for NE/SE, y = 1 for
// SW/SE), G an arc radius in cells or 0 for a 45-degree chamfer through the
// cell, BA a point offset by 128 cells: the arc's centre on the floor plane,
// or the x of a chamfer run's upper end.

ivec4 shape_at(sampler2D shapes, vec2 cell) {
	if (any(lessThan(cell, vec2(0.0))) || any(greaterThanEqual(cell, vec2(textureSize(shapes, 0))))) {
		return ivec4(0);
	}
	return ivec4(round(texelFetch(shapes, ivec2(cell), 0) * 255.0));
}

vec2 shape_point(ivec4 shape, vec2 cell) {
	return cell + vec2(shape.ba - ivec2(128));
}

// Signed distance (cells) of p from the outline through a cut cell, positive
// on its wall side.
float shape_side(ivec4 shape, vec2 p, vec2 cell) {
	if (shape.g == 0) {
		vec2 corner = vec2(shape.r == 2 || shape.r == 4 ? 1.0 : 0.0, shape.r >= 3 ? 1.0 : 0.0);
		return dot(p - cell - 0.5, normalize(vec2(0.5) - corner));
	}
	return length(p - shape_point(shape, cell)) - float(shape.g);
}
