shader_type canvas_item;

// Oblique (3/4) dungeon walls from the wall grid, drawn over the floor and the
// original wall-mass tiles. mask_tex is a signed distance to the wall outline
// (cells, positive inside walls). A wall top is a wall whose cell below is also
// wall: top(p) = min(f(p), f(p + 1 cell down)); the remaining wall cells above
// floor show their vertical face. Wall tops are left to the masonry sprites that
// DungeonDepthPass lays along the outline; here they only recede: the mass
// darkens with distance from the rim so the architecture reads in front of it.

uniform sampler2D mask_tex : filter_linear, repeat_disable;
// Extra face height in cells per cell (DungeonDepthPass.FACE_LIFT, currently zero).
uniform sampler2D lift_tex : filter_nearest, repeat_disable;
uniform sampler2D face_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
// Wall kit (DungeonDepthPass): its first frame is a wall-end pilaster, and one
// texel per cell names the piece (bit 0 left end, bit 1 right end, bit 2 a gate
// wing: a wall cell beside a gateway shown as face although wall lies below, so
// the gate stands in a stretch of its own wall instead of in the rock mass).
uniform bool use_kit = false;
uniform sampler2D kit_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D module_tex : filter_nearest, repeat_disable;
// Cut wall cells (dungeon_depth_shape.gdshaderinc). SE (4) and SW (3) cuts turn
// a far face diagonal or round: its foot follows the cut.
uniform bool use_cuts = false;
uniform sampler2D cut_tex : filter_nearest, repeat_disable;
uniform vec2 grid_size = vec2(21.0, 35.0);
uniform float sdf_range = 1.5;
uniform float face_span = 3.0;
uniform vec3 face_tint = vec3(1.0);
// Rim width in cells; must match DungeonDepthPass.RIM.
uniform float band = 0.30;
// Mass darkening just beyond the rim and at sdf_range cells from it.
uniform float mass_near = 0.24;
uniform float mass_far = 0.52;
// The face foot is chipped harder than other edges: a ruler-straight base line
// reads as a cut, not as masonry standing on a floor.
uniform float edge_noise = 0.035;
uniform float foot_noise = 0.06;
// Cycles per cell of the edge noise: chipped stones, not waves.
uniform float noise_scale = 1.7;
// Face texture rows kept at their painted size at the top (cornice) and bottom
// (base) of a face; a taller face repeats the courses between them.
const float FACE_CAP = 0.24;

#include "res://assets/shaders/dungeon_depth_shape.gdshaderinc"

float field(vec2 p) {
	return (texture(mask_tex, p / grid_size).r - 0.5) * 2.0 * sdf_range;
}

float threshold(vec2 p) {
	return (texture(noise_tex, p * noise_scale / 8.0).r - 0.5) * edge_noise * 2.0;
}

// Extra threshold on the floor side of a face foot (a face above, floor below).
float foot(vec2 p) {
	// Either zero step makes the foot threshold zero without sampling noise.
	if (field(p - vec2(0.0, 0.3)) < 0.0) {
		return 0.0;
	}
	if (field(p + vec2(0.0, 0.3)) > 0.0) {
		return 0.0;
	}
	return (texture(noise_tex, p * vec2(0.9, 2.1)).r - 0.5) * foot_noise * 2.0;
}

// A wall-end pilaster protrudes: its outer side face is in shade and it casts a
// narrow shadow on the wall beside it (u runs from the wall end inward).
float end_shade(float u) {
	float side = mix(0.55, 1.0, smoothstep(0.0, 0.07, u));
	float cast = u < 0.28 ? 1.0 : mix(0.70, 1.0, smoothstep(0.30, 0.40, u));
	return side * cast;
}

float cap_rows(float from_top, float height) {
	if (from_top < FACE_CAP) {
		return from_top;
	}
	if (height - from_top < FACE_CAP) {
		return 1.0 - (height - from_top);
	}
	return FACE_CAP + mod(from_top - FACE_CAP, 1.0 - 2.0 * FACE_CAP);
}

void fragment() {
	vec2 p = UV * grid_size;
	float here = field(p);
	float lift = texture(lift_tex, (floor(p) + 0.5) / grid_size).r;
	// A wall top needs wall both one cell and one face height below; checking
	// only the far point would see through a one-cell floor to the wall beyond.
	float below_near = field(p + vec2(0.0, 1.0));
	float below = below_near;
	// At zero lift both samples have exactly the same coordinate.
	if (lift != 0.0) {
		below = min(below_near, field(p + vec2(0.0, 1.0 + lift)));
	}
	float top = min(here, below);
	int piece = int(texelFetch(module_tex, ivec2(clamp(floor(p), vec2(0.0), grid_size - 1.0)), 0).r * 255.0 + 0.5);
	bool wing = (piece & 4) != 0 && here > 0.0;
	if (top > 0.0 && !wing) {
		// Behind the rim the mass recedes into darkness, keeping its dressing readable.
		COLOR = vec4(0.0, 0.0, 0.0, mix(mass_near, mass_far, smoothstep(band, sdf_range, top)));
	} else {
		float t = threshold(p);
		if (wing || here > (use_kit ? 0.0 : t) + foot(p)) {
			// Kit walls end in pilasters, so only the face foot stays chipped.
			// The floor line below this face, and how far down the face p lies.
			float base = floor(p.y) + (!wing && below_near > 0.0 ? 2.0 : 1.0);
			float height = 1.0 + lift;
			// Across-face coordinate in cells; a turned face is longer than its width.
			float along = p.x;
			// x of the floor-side normal of a turned face (0 on a straight face):
			// positive turned away from the light (SE), negative toward it (SW).
			float turn = 0.0;
			bool turned = false;
			if (use_cuts && !wing) {
				vec2 owner = floor(p);
				ivec4 cut = shape_at(cut_tex, owner);
				if (cut.r != 4 && cut.r != 3) {
					owner.y += 1.0;
					cut = shape_at(cut_tex, owner);
				}
				if (cut.r == 4 || cut.r == 3) {
					turned = true;
					vec2 point = shape_point(cut, owner);
					if (cut.g == 0) {
						float fx = fract(p.x);
						base = owner.y + (cut.r == 4 ? 1.0 - fx : fx);
						// Continuous with the straight face at the run's upper end.
						along = point.x + (p.x - point.x) * 1.4142;
						turn = cut.r == 4 ? 0.7071 : -0.7071;
					} else {
						float radius = float(cut.g);
						float dx = clamp(p.x - point.x, -radius, radius);
						base = point.y - sqrt(radius * radius - dx * dx);
						// Arc length from the top of the curve, where the straight face joins it.
						along = point.x + radius * asin(dx / radius);
						turn = -dx / radius;
					}
				}
			}
			float from_top = p.y - (base - height);
			float v = from_top / height;
			vec2 face_uv = vec2(along / face_span, cap_rows(from_top, height));
			// A turned face's slope would add the row change to the across gradient and
			// pick a blurrier mip than a straight face; filter along the face axes.
			vec2 grad_x = dFdx(face_uv);
			vec2 grad_y = dFdy(face_uv);
			if (turned) {
				grad_x.y = 0.0;
				grad_y.x = 0.0;
			}
			vec3 face = textureGrad(face_tex, face_uv, grad_x, grad_y).rgb;
			float u = fract(p.x);
			if (!use_kit && wing) {
				// Without a kit a wing still ends as a corner turning away from the light.
				face *= (piece & 1) != 0 ? end_shade(u) : 1.0;
				face *= (piece & 2) != 0 ? end_shade(1.0 - u) : 1.0;
			}
			if (use_kit) {
				// Gradients of the continuous coordinate: fract() would pick a tiny mip at cell seams.
				vec2 gx = vec2(dFdx(p.x) * 0.25, dFdx(face_uv.y));
				vec2 gy = vec2(dFdy(p.x) * 0.25, dFdy(face_uv.y));
				// The pilaster is gone by 36 % of the cell; sampling further would bleed
				// the neighbouring atlas frame in at the cell's inner edge.
				if ((piece & 1) != 0 && u < 0.4) {
					vec4 end_piece = textureGrad(kit_tex, vec2(u * 0.25, face_uv.y), gx, gy);
					face = mix(face, end_piece.rgb, end_piece.a) * end_shade(u);
				}
				if ((piece & 2) != 0 && u > 0.6) {
					vec4 end_piece = textureGrad(kit_tex, vec2((1.0 - u) * 0.25, face_uv.y), gx, gy);
					face = mix(face, end_piece.rgb, end_piece.a) * end_shade(1.0 - u);
				}
			}
			face *= face_tint;
			float shade = 1.0;
			shade *= mix(0.76, 1.0, smoothstep(0.0, 0.20, v));
			shade *= mix(1.0, 0.80, smoothstep(0.75, 1.0, v));
			// Darker where the face turns into a side wall.
			// A wing stands on wall, so the side test would shade all of it.
			if (turned) {
				// 0.84 on an SE diagonal, 1.04 on an SW one; an arc shades by its normal.
				shade *= turn > 0.0 ? mix(1.0, 0.84, turn / 0.7071) : mix(1.0, 1.04, -turn / 0.7071);
			} else if (!wing) {
				float side = max(min(field(p + vec2(0.32, 0.0)), field(p + vec2(0.32, height))),
					min(field(p - vec2(0.32, 0.0)), field(p + vec2(-0.32, height))));
				shade *= mix(1.0, 0.84, smoothstep(t, t + 0.12, side));
			}
			COLOR = vec4(face * shade, 1.0);
		} else {
			// Floor: soft occlusion along every wall, deeper under faces, and
			// a short cast shadow from wall tops toward the lower right.
			float ao = smoothstep(t - 0.55, t + 0.05, here);
			float under_face = smoothstep(t - 0.6, t + 0.05, field(p - vec2(0.0, 0.25)));
			vec2 s = p - vec2(0.16, 0.22);
			float cast = smoothstep(t - 0.18, t + 0.08, min(field(s), field(s + vec2(0.0, 1.0))));
			// A tight contact shadow where the face meets the floor.
			float contact = (1.0 - smoothstep(0.0, 0.16, -here)) * step(0.0, field(p - vec2(0.0, 0.2)));
			float shadow = max(max(max(ao * 0.40, under_face * 0.30), cast * 0.34), contact * 0.42);
			COLOR = vec4(0.0, 0.0, 0.0, shadow);
		}
	}
}
