shader_type canvas_item;

// Horizontal highlight sweep for boss entrance and level-up moments.
// Drive scan_progress from 0.0 to ~1.3 with a Tween in VFXManager.gd;
// values above 1.0 let the bar travel fully off the bottom of the sprite.

group_uniforms scan;
// 0.0 = bar at top, 1.0+ = bar below sprite.
uniform float scan_progress : hint_range(0.0, 1.5) = 0.0;
// Half-height of the glow band in UV space.
uniform float scan_width    : hint_range(0.02, 0.3) = 0.12;
// Color and alpha of the scan glow.
uniform vec4  scan_color    : source_color = vec4(1.0, 1.0, 1.0, 0.8);
group_uniforms;

void fragment() {
	vec4 col = texture(TEXTURE, UV);

	// Distance from the current scanline position (in UV.y).
	float dist = abs(UV.y - scan_progress);

	// Intensity falls off linearly from the centre of the band to its edge,
	// then pow() sharpens the falloff to give a crisp leading edge.
	float scan_intensity = max(0.0, 1.0 - dist / scan_width);
	scan_intensity = pow(scan_intensity, 1.5);

	// Additive glow on top of the sprite. Multiply by col.a so the glow
	// does not bleed into fully transparent regions.
	vec4 scanned = col;
	scanned.rgb += scan_color.rgb * scan_color.a * scan_intensity * col.a;
	scanned.rgb  = clamp(scanned.rgb, 0.0, 1.0);

	COLOR = scanned;
}
