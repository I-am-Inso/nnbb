// dungeon_floor_tonal.gdshader — subtle tonal + surface-relief variation for
// the dungeon FloorLayer AND WallLayer (2026-05-18; Phase C dual-frequency).
//
// The floor / walls render from a small set of near-identical tiles, so even
// with weighted variants the macro field can read as a flat grid. This shader
// modulates each pixel by TWO octaves of noise, both sampled in WORLD space
// (via the layer-local VERTEX, which is camera-stable — the camera pans by
// canvas_transform, not by moving the layer):
//   • low frequency  (value_amp) — a soft tonal drift spanning many tiles,
//     dissolving the grid pattern.
//   • mid frequency  (grain_amp) — a faster octave (~2-tile period, offset to
//     decorrelate it from the low octave) giving the surface visible relief
//     so a wall / floor reads as textured stone, not a flat colour mass.
//
// One shader, two materials: the FloorLayer material uses the defaults below;
// the WallLayer material (built in DungeonFloorView._setup_wall_tonal_material)
// dials value_amp down and hue_amp to 0 so wall relief never erodes the
// floor↔wall contrast gap or thermally shifts the wall palette.
//
// Compatibility-renderer safe. The optional continuous surface path uses
// explicit gradients to keep mip selection stable across texture wraps.
shader_type canvas_item;
render_mode blend_mix;

// Seamless tiling noise field — assigned a NoiseTexture2D from GDScript.
uniform sampler2D noise_tex : repeat_enable, filter_linear;
// Low-frequency peak brightness swing, ± fraction (0.11 = ±11% value).
uniform float value_amp : hint_range(0.0, 0.2) = 0.11;
// Tiny warm/cool hue drift coupled to the low-frequency noise sign.
uniform float hue_amp : hint_range(0.0, 0.1) = 0.025;
// World-pixels → low-freq noise UV. 1/700 ≈ one period every ~10 tiles (72px).
uniform float noise_scale = 0.00143;
// Phase C — mid-frequency surface-relief octave.
// Peak brightness swing of the relief octave, ± fraction.
uniform float grain_amp : hint_range(0.0, 0.15) = 0.055;
// World-pixels → relief-octave UV. ~0.0064 ≈ one period every ~2 tiles.
uniform float grain_scale = 0.0064;
// Opt-in material response; existing dungeon palettes retain their defaults.
uniform float material_contrast = 1.0;
uniform float material_brightness = 1.0;
uniform float relief_strength = 0.0;
uniform bool continuous_surfaces = false;
uniform bool floor_surface = false;
uniform float material_span = 864.0;
uniform float terrain_padding = 0.0;
uniform sampler2D material_tex : filter_linear_mipmap;
uniform sampler2D surface_mask : filter_nearest;
uniform bool use_wall_joins = false;
uniform sampler2D wall_joins : filter_nearest;
uniform vec2 wall_grid_origin = vec2(0.0);
// Cut wall cells (DungeonDepthPass.shape_texture): the WallLayer drops the part
// on the floor side of the chamfer or arc, so the floor tile laid under it shows.
uniform bool use_wall_cuts = false;
uniform sampler2D wall_cuts : filter_nearest;

#include "res://assets/shaders/dungeon_depth_shape.gdshaderinc"

const float CELL = 72.0;
const int ATLAS_COLUMNS = 6;

varying vec2 world_pos;
varying vec2 material_pos;

void vertex() {
	// VERTEX is in the layer's local space, which is fixed world space —
	// the camera moves the canvas_transform, not this layer.
	world_pos = VERTEX;
	material_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	if (use_wall_cuts) {
		vec2 local = (material_pos - wall_grid_origin) / CELL;
		vec2 cut_cell = floor(local);
		ivec4 cut = shape_at(wall_cuts, cut_cell);
		if (cut.r != 0 && shape_side(cut, local, cut_cell) < 0.0) {
			discard;
		}
	}
	vec2 sample_uv = UV;
	vec4 tex = texture(TEXTURE, sample_uv);
	vec3 mask = vec3(0.0, 0.0, 1.0);
	float stride = CELL + 2.0 * terrain_padding;
	vec2 runtime_pixel = UV / TEXTURE_PIXEL_SIZE;
	vec2 atlas_cell = floor(runtime_pixel / stride);
	if (continuous_surfaces) {
		if (floor_surface) {
			// The floor layer never contains a wall tile.
			mask = vec3(1.0, 0.0, 1.0);
		} else {
			// TileMap draws a padded runtime atlas; the authored mask is unpadded.
			vec2 pixel = clamp(runtime_pixel - atlas_cell * stride - terrain_padding, vec2(0.5), vec2(CELL - 0.5));
			mask = texelFetch(surface_mask, ivec2(atlas_cell * CELL + pixel), 0).rgb;
			if (use_wall_joins && mask.g > 0.5) {
				ivec2 world_cell = ivec2(floor((material_pos - wall_grid_origin) / CELL));
				world_cell = clamp(world_cell, ivec2(0), textureSize(wall_joins, 0) - ivec2(1));
				int flags = int(round(texelFetch(wall_joins, world_cell, 0).r * 255.0));
				int corner = (pixel.x >= CELL * 0.5 ? 1 : 0) + (pixel.y >= CELL * 0.5 ? 2 : 0);
				if ((flags & (1 << corner)) != 0) {
					int source = corner < 2 ? 8 + corner : 4 + corner;
					vec2 patch = vec2(float(source % ATLAS_COLUMNS), float(source / ATLAS_COLUMNS));
					vec3 join = texelFetch(surface_mask, ivec2(patch * CELL + pixel), 0).rgb;
					if (join.g < 0.5) {
						// Only fill the cutout. Preserve the original face and floor lip.
						atlas_cell = patch;
						mask = join;
						sample_uv = (patch * stride + terrain_padding + pixel) * TEXTURE_PIXEL_SIZE;
						tex = textureLod(TEXTURE, sample_uv, 0.0);
					}
				}
			}
		}
		// Both native quilts sample below 1 world pixel per source pixel.
		float side = float(textureSize(material_tex, 0).y);
		vec2 dx = dFdx(material_pos / material_span) * vec2(0.5, 1.0);
		vec2 dy = dFdy(material_pos / material_span) * vec2(0.5, 1.0);
		// Keep the complete mip filter footprint inside each atlas half.
		// A base-level half texel lets foundation colour bleed onto floor wraps.
		float footprint = max(length(dx * vec2(side * 2.0, side)), length(dy * vec2(side * 2.0, side)));
		float padding = 0.5 * exp2(ceil(log2(max(footprint, 1.0)))) / side;
		vec2 p = clamp(fract(material_pos / material_span), vec2(padding), vec2(1.0 - padding));
		vec3 floor_material = textureGrad(material_tex, vec2(p.x * 0.5, p.y), dx, dy).rgb;
		vec3 foundation = textureGrad(material_tex, vec2(0.5 + p.x * 0.5, p.y), dx, dy).rgb;
		tex.rgb = tex.rgb * (1.0 - mask.r - mask.g) + (floor_material * mask.r + foundation * mask.g) * mask.b;
	}
	// Low-frequency tonal drift.
	float n = texture(noise_tex, world_pos * noise_scale).r - 0.5;        // [-0.5, 0.5]
	// Mid-frequency relief — offset into a different region of the seamless
	// field so it is decorrelated from the low octave (not just a scaled copy).
	float g = texture(noise_tex, world_pos * grain_scale + vec2(0.37, 0.61)).r - 0.5;
	vec3 c = tex.rgb * (1.0 + n * 2.0 * value_amp + g * 2.0 * grain_amp);
	// soft thermal drift — lighter patches lean warm, darker lean cool
	c.r += n * hue_amp;
	c.b -= n * hue_amp;
	c = (c - vec3(0.32)) * material_contrast + vec3(0.32);
	if (relief_strength > 0.0 && mask.r + mask.g < 0.5) {
		// A restrained height approximation, not a replacement for authored normals.
		// Clamp to this atlas cell so neighbouring tile IDs cannot bleed into relief.
		vec2 lo = (atlas_cell * stride + terrain_padding + 0.5) * TEXTURE_PIXEL_SIZE;
		vec2 hi = lo + TEXTURE_PIXEL_SIZE * (CELL - 1.0);
		vec3 weights = vec3(0.299, 0.587, 0.114);
		float left = dot(texture(TEXTURE, clamp(sample_uv - vec2(TEXTURE_PIXEL_SIZE.x, 0.0), lo, hi)).rgb, weights);
		float right = dot(texture(TEXTURE, clamp(sample_uv + vec2(TEXTURE_PIXEL_SIZE.x, 0.0), lo, hi)).rgb, weights);
		float up = dot(texture(TEXTURE, clamp(sample_uv - vec2(0.0, TEXTURE_PIXEL_SIZE.y), lo, hi)).rgb, weights);
		float down = dot(texture(TEXTURE, clamp(sample_uv + vec2(0.0, TEXTURE_PIXEL_SIZE.y), lo, hi)).rgb, weights);
		NORMAL = normalize(vec3(vec2(left - right, up - down) * relief_strength, 1.0));
	}
	COLOR = vec4(clamp(c * material_brightness, 0.0, 1.0), tex.a);
}
