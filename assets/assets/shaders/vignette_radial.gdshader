// vignette_radial.gdshader — parameterized radial darken + tint for cinematic moments.
//
// Authored 2026-05-27 for the Phase 1 VFX/animation polish pass. Applied to
// a full-screen ColorRect inside a high-layer CanvasLayer (above gameplay,
// below ScreenFader). Output is a tint with alpha proportional to distance
// from the configured center — so the center stays clear and the edges
// darken / tint to taste.
//
// Use cases:
//   • Boss room corridor approach — vignette darkens from edges before split-screen intro
//   • Defeat fade — darker red vignette pulses on hero death
//   • Finale chamber — slow cosmic-tinted vignette breathes during the choice prompt
//
// Compatibility-renderer safe: no derivatives, no loops, no texture sampling.
// Authored for ColorRect.material (a CanvasItem ShaderMaterial).
shader_type canvas_item;
render_mode blend_mix;

// Center of the clear region in UV space (default (0.5, 0.5) = screen center).
uniform vec2 center = vec2(0.5, 0.5);
// Distance from center where the vignette starts ramping up (UV units).
// 0.0 = darkening starts at center; 0.5 = starts at half-screen radius.
uniform float inner_radius : hint_range(0.0, 1.0) = 0.35;
// Distance from center where the vignette reaches full strength.
// outer_radius must be > inner_radius for the smoothstep to be well-defined.
uniform float outer_radius : hint_range(0.0, 1.5) = 0.85;
// Tint applied at the dark edges. Use Color(0,0,0,1) for pure darken, or
// Color(0.6,0.05,0.05,1) for blood-red defeat, Color(0.1,0.05,0.3,1) for void.
uniform vec4 tint_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
// Master strength multiplier — lets the caller tween 0→1 for a fade-in vignette.
uniform float strength : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	// distance() returns the L2 norm. Since UV is roughly (0..1) on both axes,
	// the max meaningful distance is ~0.707 (corner). outer_radius up to 1.5
	// lets the caller push the falloff beyond the corners if needed.
	float d = distance(UV, center);
	float t = smoothstep(inner_radius, outer_radius, d);
	// Output the tint with alpha = falloff × strength × tint alpha. The ColorRect
	// underneath does the actual blending via render_mode blend_mix.
	COLOR = vec4(tint_color.rgb, t * strength * tint_color.a);
}
