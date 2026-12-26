shader_type canvas_item;

// Shader-driven hero/enemy death: settle, desaturate, darken and dissolve.
//
// death_progress: 0.0 = full original color (alive), 1.0 = grayscale + 70%
// darkened (dead corpse). Animated over 650ms (enemy) / 800ms (hero) in
// CombatUIController._fire_death_fade_effect. Final state (progress=1.0)
// is held until the figure is reused by a living combatant.
//
// This shader is applied to the enemy TextureRect sprite at death time,
// replacing any prior material (hit_flash.gdshader) so the darkening is
// not blocked by the Compatibility renderer's canvas shader pipeline.
//
// Intentionally does NOT use node modulate — modulate is bypassed by
// custom canvas_item shaders on the Compatibility renderer path.

uniform float death_progress : hint_range(0.0, 1.0) = 0.0;
uniform float corpse_alpha : hint_range(0.0, 1.0) = 0.30;
uniform float settle : hint_range(0.0, 0.05) = 0.025;
// Lower for a figure whose own colours are already dark (the live 3D hero), so the corpse stays readable.
uniform float darken : hint_range(0.0, 1.0) = 0.70;
uniform float desaturate : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 death_uv = UV - vec2(0.0, settle * death_progress);
	vec4 albedo = texture(TEXTURE, death_uv);
	albedo.a *= step(0.0, death_uv.y);
	// Luminance-preserving desaturation (Rec. 601 coefficients).
	float gray = dot(albedo.rgb, vec3(0.299, 0.587, 0.114));
	vec3 desaturated = mix(albedo.rgb, vec3(gray), death_progress * desaturate);
	// Darken toward black: 70% at full progress for a dark corpse silhouette.
	vec3 darkened = mix(desaturated, vec3(0.0), death_progress * darken);
	COLOR = vec4(darkened, albedo.a * mix(1.0, corpse_alpha, death_progress));
}
