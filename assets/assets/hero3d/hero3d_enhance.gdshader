shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// The enhancement light of the item icon (item_enhancement_aura.gdshader) and the unique backlight
// (item_unique_backlight.gdshader), carried by a card in the held item's own plane (HeroActor3D).
// UV is the item's icon frame padded by PAD on every side, so the light can run past the icon
// border; halo_field is the icon mask's G channel rebuilt from the solid's own picture (1 at the
// silhouette, 0 at 32 of 256 icon px out; tools/weapon_display/godot/export_items.gd).
const float PAD = 0.125;

uniform sampler2D icon : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D halo_field : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D filaments : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec4 aura_color : source_color = vec4(0.36, 0.69, 1.0, 1.0);
uniform float strength : hint_range(0.0, 1.5) = 0.8;
uniform bool unique_backlight = false;
uniform bool reduced_motion = false;
// Metres the light is pushed away from the camera in the depth test only: body parts that close
// behind the item (hood, face, chest) cover it, so it never lights the hero, only the air around the item.
uniform float depth_push = 0.06;

float ribbon(vec2 uv, float offset, float phase, float t) {
	float curve = offset + sin(uv.y * 6.2 + phase + t * 0.32) * 0.17;
	curve += sin(uv.y * 11.0 + phase * 1.6 - t * 0.21) * 0.04;
	float d = abs(uv.x - curve);
	return exp(-d * d / 0.00035) * 0.24 + exp(-d * d / 0.0025) * 0.17;
}

void fragment() {
	vec4 clip = PROJECTION_MATRIX * vec4(VERTEX - vec3(0.0, 0.0, depth_push), 1.0);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	DEPTH = clip.z / clip.w * 0.5 + 0.5;
#else
	DEPTH = clip.z / clip.w;
#endif
	vec2 uv = UV * (1.0 + 2.0 * PAD) - vec2(PAD);
	bool in_frame = all(greaterThanEqual(uv, vec2(0.0))) && all(lessThanEqual(uv, vec2(1.0)));
	float inside = in_frame ? smoothstep(0.2, 0.6, texture(icon, uv).a) : 0.0;
	float field = texture(halo_field, UV).r;
	// A card seen edge-on would squeeze the light into a hard line along the blade.
	float facing = smoothstep(0.04, 0.22, abs(dot(normalize(NORMAL), VIEW)));
	float t = reduced_motion ? 0.0 : TIME;
	float outside = (1.0 - inside) * facing;
	if (unique_backlight) {
		vec2 flow_uv = vec2(uv.x + uv.y * 0.16, uv.y);
		float strands = ribbon(flow_uv, 0.16, 0.3, t) + ribbon(flow_uv, 0.30, 2.1, t);
		strands += ribbon(flow_uv, 0.86, 4.0, t) + ribbon(flow_uv, 0.98, 1.3, t);
		float rear = field * field * 0.35 + field * 0.12 + strands * smoothstep(0.0, 0.45, field) * 2.0;
		ALBEDO = aura_color.rgb;
		ALPHA = clamp(rear * strength, 0.0, 0.9) * outside;
	} else {
		vec2 warp = vec2(sin(uv.y * 11.0 + t * 0.9), sin(uv.x * 9.0 - t * 0.8)) * 0.025;
		vec4 first = texture(filaments, uv + warp + vec2(t * 0.045, -t * 0.08));
		vec4 second = texture(filaments, vec2(1.0 - uv.y, uv.x) - warp + vec2(0.31 - t * 0.07, 0.19 + t * 0.04));
		float wires_first = (smoothstep(0.26, 0.78, first.g) + first.g * 0.10) * first.a;
		float wires_second = (smoothstep(0.26, 0.78, second.g) + second.g * 0.10) * second.a;
		float light = max(wires_first, wires_second) * 2.4 + min(wires_first, wires_second) * 0.6;
		float hot = max(smoothstep(0.25, 0.65, first.r) * first.a, smoothstep(0.25, 0.65, second.r) * second.a);
		ALBEDO = mix(aura_color.rgb, vec3(1.0), hot * 0.75);
		ALPHA = clamp(light * strength, 0.0, 0.98) * smoothstep(0.0, 0.75, field) * outside;
	}
}
