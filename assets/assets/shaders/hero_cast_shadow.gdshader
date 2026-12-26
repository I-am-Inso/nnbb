shader_type canvas_item;

// A figure's own silhouette laid on the floor from its soles (FightActorSprite.set_cast_shadow): dark and
// sharp where it touches the floor, softer and fainter towards the crown, as under a light above and
// behind it. The node draws the frame upside down and flattened; this pass shears it and turns it to shade.
uniform float soles_v : hint_range(0.0, 1.0) = 0.9;
// The soles' row in the node's own pixels (the row the shear pivots on) and the sideways lean per pixel
// below it.
uniform float soles_y = 0.0;
uniform float lean = 0.0;
uniform float strength : hint_range(0.0, 1.0) = 0.8;
// Blur radius in frame UV at the crown's end; the contact stays crisp.
uniform float softness : hint_range(0.0, 0.05) = 0.014;
// The frame's region inside its texture (offset, size in texture UV): an atlas frame's UV spans the atlas.
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);
// Per-foot contact (0 off: one soles row for the whole figure, as in fights). Seen from above, a foot set
// further back stands higher on screen than the soles' row, so a shadow flipped from that row starts below
// it, detached. With contact on, HeroActor3D passes where each foot meets the floor (frame UV, z = how
// planted, 1 on the floor): every column flips the silhouette from the floor line through the two feet,
// and a dense pool lies under each planted foot. The node then reaches foot_band above the soles and the
// fragment maps rows itself (vertical UV unused).
uniform float contact : hint_range(0.0, 1.0) = 0.0;
uniform float foot_band = 0.12;
uniform vec3 foot_a = vec3(0.4, 0.9, 1.0);
uniform vec3 foot_b = vec3(0.6, 0.9, 1.0);
// The frame's drawn size and its flattened height (the shadow's full length), in node pixels; flip mirrors
// the frame (flip_h). The per-foot pass shears in the fragment, from each column's own floor line.
uniform float drawn_h = 1.0;
uniform float drawn_w = 1.0;
uniform float depth = 1.0;
uniform bool flip = false;

varying vec2 local;

void vertex() {
	local = VERTEX;
	if (contact <= 0.0) {
		VERTEX.x += max(VERTEX.y - soles_y, 0.0) * lean;
	}
}

void fragment() {
	// Each pass picks the silhouette texel to read (sample_uv, blur radius r) and how much of it shades
	// (weight); the soft read itself is shared below.
	vec2 sample_uv = UV;
	float r = 0.0;
	float weight = 0.0;
	float pool = 0.0;
	if (contact <= 0.0) {
		float v = (UV.y - region.y) / region.w;
		float reach = clamp((soles_v - v) / max(soles_v, 0.01), 0.0, 1.0);
		r = softness * region.w * (0.1 + reach);
		// Nothing below the soles: that part of the frame is the floor the figure stands on, not the figure.
		float above = 1.0 - smoothstep(soles_v - 0.004, soles_v + 0.004, v);
		weight = strength * mix(1.0, 0.25, reach) * above;
	} else {
		// The floor line under the figure runs through both feet (a plane seen from above), never above the
		// band the node reaches.
		vec3 near_foot = foot_a.x < foot_b.x ? foot_a : foot_b;
		vec3 far_foot = foot_a.x < foot_b.x ? foot_b : foot_a;
		float far_x = max(far_foot.x, near_foot.x + 0.0001);
		float lowest = soles_v - foot_band;
		float here = local.x / drawn_w;
		float u0 = flip ? 1.0 - here : here;
		float c = max(mix(near_foot.y, far_foot.y, smoothstep(near_foot.x, far_x, u0)), lowest);
		// Node pixels below that floor line; the silhouette leans away from the light from there down.
		float t = local.y - soles_y + (soles_v - c) * drawn_h;
		float along = clamp((here * drawn_w - max(t, 0.0) * lean) / drawn_w, 0.0, 1.0);
		float u = flip ? 1.0 - along : along;
		c = max(mix(near_foot.y, far_foot.y, smoothstep(near_foot.x, far_x, u)), lowest);
		t = local.y - soles_y + (soles_v - c) * drawn_h;
		// A soft oval under each planted foot, a little wider than the boot and centred just below its contact.
		for (int i = 0; i < 2; i++) {
			vec3 f = i == 0 ? foot_a : foot_b;
			float fy = soles_y - (soles_v - f.y) * drawn_h;
			vec2 d = vec2((u0 - f.x) / 0.075, (local.y - fy - 0.006 * drawn_h) / (0.022 * drawn_h));
			pool = max(pool, (1.0 - smoothstep(0.35, 1.0, length(d))) * f.z);
		}
		pool *= contact * 0.8;
		// The frame row it shows, flipped and flattened. Above the floor line (the band kept for a back foot)
		// and past the crown there is nothing to read.
		float v = c - t / max(depth, 1.0);
		if (t >= 0.0 && v >= 0.0) {
			float reach = clamp((c - v) / max(c, 0.01), 0.0, 1.0);
			sample_uv = vec2(region.x + u * region.z, region.y + v * region.w);
			r = softness * region.w * (0.1 + reach);
			weight = strength * mix(1.0, 0.25, reach);
		}
	}
	float shade = 0.0;
	if (weight > 0.0) {
		float a = texture(TEXTURE, sample_uv).a * 4.0;
		a += texture(TEXTURE, sample_uv + vec2(r, 0.0)).a + texture(TEXTURE, sample_uv - vec2(r, 0.0)).a;
		a += texture(TEXTURE, sample_uv + vec2(0.0, r)).a + texture(TEXTURE, sample_uv - vec2(0.0, r)).a;
		a += texture(TEXTURE, sample_uv + vec2(r, r) * 0.7).a + texture(TEXTURE, sample_uv - vec2(r, r) * 0.7).a;
		a += texture(TEXTURE, sample_uv + vec2(r, -r) * 0.7).a + texture(TEXTURE, sample_uv - vec2(r, -r) * 0.7).a;
		shade = a / 12.0 * weight;
	}
	COLOR = vec4(0.0, 0.0, 0.0, max(shade, pool));
}
