shader_type spatial;
render_mode unshaded, cull_disabled;

// The icon is already painted with its own light; the solid adds only what changes as it turns, in
// view space. In fights it stays lit from the screen's upper left: a soft key, a faint fill, a highlight
// and a darkened rim; on a lit stage it takes the room's lights instead (`stage`). Steel (bright, unsaturated texels) gets a sharper, stronger highlight and a
// sky/ground reflection. COLOR.a is the texture weight: 0 on plain shield and book backs, whose
// COLOR.rgb is the colour. Plain vertices with uv.y exactly 1 or 0 are a book's edge (page block /
// spine) and uv.x runs from the front face to the back: cover boards at both faces, page lines between.
// The fight path is the same material as the stand's puppet.gd _lit_material.
// Anisotropic, and half a mip level sharper: blades are seen edge-on and the cut icon is minified
// 2-4x at game size, where plain trilinear blends down to mush.
uniform sampler2D icon : source_color, filter_linear_mipmap_anisotropic;
// The looks' hands are closed mittens without fingers, so a handle drawn through the fist lies on top
// of it. Inside the volume of each holding fist (xyz = fist centre in this mesh's space, w = weight)
// the solid's depth is pushed away from the camera by grip_push metres, so the hand surface wins the
// depth test there and reads as wrapped around the grip. Only depth changes (the camera is
// orthographic), never the drawn shape. HeroActor3D sets these from the posed hands every frame.
uniform vec4 grip_a = vec4(0.0);
uniform vec4 grip_b = vec4(0.0);
// Fist axis (thumb to little finger) in mesh space; half the fist's width along it and its radius around it.
uniform vec3 grip_axis = vec3(0.0, 1.0, 0.0);
uniform float grip_half = 0.045;
uniform float grip_radius = 0.04;
uniform float grip_push = 0.0;
// Where the key comes from (view space): the screen's upper left in fights.
uniform vec3 key_dir = vec3(-0.45, 0.65, 0.6);
// 1 while the figure stands in a lit stage (HeroActor3D.set_stage_light): the solid then takes the same
// lights as the body (hero3d_stage_lit.gdshader, same names and meaning), so a held item is lit by the
// room the hero is lit by. 0 in fights, which keep the painted icon's own light.
uniform float stage = 0.0;
uniform vec3 key_color = vec3(1.0);
uniform float key_energy = 1.0;
uniform vec3 ambient_color = vec3(0.88, 0.86, 0.84);
uniform vec3 rim_color = vec3(0.6, 0.72, 0.9);
uniform float rim_energy = 1.0;
uniform float flicker = 0.0;
uniform float spec_energy = 2.0;
uniform float env_energy = 0.1;
uniform float light_tint = 0.15;
// Linear gain: the icon is painted at the brightness of a solid at the room screens' exposure, and a
// stage exposed over that (the small map figure) lifts it by the same stops as the body.
uniform float gain = 0.85;

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

varying vec3 local_pos;
varying float flame;

void vertex() {
	local_pos = VERTEX;
	flame = 1.0 - flicker * 0.35 * (0.5 + 0.30 * sin(TIME * 7.3) + 0.15 * sin(TIME * 13.1 + 1.7) + 0.05 * sin(TIME * 31.0));
}

// A light's colour at the solid: its own brightness, its hue only at light_tint strength.
vec3 balanced(vec3 col) {
	float y = dot(col, LUMA);
	return y * mix(vec3(1.0), col / max(y, 0.001), light_tint);
}

// The room's light arriving on a surface facing n (view space): hemisphere ambient, wrapped key, a
// soft fill from the viewer's side, as the body receives it.
vec3 stage_light(vec3 n, vec3 l, vec3 key_c, vec3 room) {
	float wrap = max((dot(n, l) + 0.3) / 1.3, 0.0);
	return room * mix(0.35, 1.0, n.y * 0.5 + 0.5) + key_c * wrap * wrap
		+ room * 0.12 * max(dot(n, normalize(vec3(0.15, 0.4, 1.0))), 0.0);
}

float grip_weight(vec3 p, vec4 g) {
	vec3 d = p - g.xyz;
	float along = dot(d, grip_axis);
	float across = length(d - grip_axis * along);
	return g.w * (1.0 - smoothstep(grip_half * 0.6, grip_half, abs(along))) * (1.0 - smoothstep(grip_radius * 0.7, grip_radius, across));
}

void fragment() {
	// Per fragment, not per vertex: decimated shafts have triangles longer than a fist.
	float w = max(grip_weight(local_pos, grip_a), grip_weight(local_pos, grip_b));
	vec4 clip = PROJECTION_MATRIX * vec4(VERTEX - vec3(0.0, 0.0, grip_push * w), 1.0);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	DEPTH = clip.z / clip.w * 0.5 + 0.5;
#else
	DEPTH = clip.z / clip.w;
#endif
	vec4 t = texture(icon, UV, -0.5);
	if (COLOR.a > 0.5 && t.a < 0.2) {
		discard;
	}
	vec3 c = mix(COLOR.rgb, t.rgb, COLOR.a);
	if (COLOR.a < 0.5 && (UV.y > 0.999 || UV.y < 0.001)) {
		bool board = UV.x < 0.1 || UV.x > 0.9;
		if (UV.y > 0.999) {
			c = board ? COLOR.rgb : vec3(0.86, 0.8, 0.66) * (0.9 + 0.1 * sin(UV.x * 94.0));
		} else {
			c = COLOR.rgb * (board ? 0.78 : 0.95);
		}
	} else if (COLOR.a < 0.5) {
		// A plain back (shield, book cover) is one flat colour on one flat face, exported dark, and
		// read as a hole in the figure. It is lifted to the value of the painted fronts' wood and leather,
		// and its outline gives it relief: the icon's alpha blurred four mips down falls off toward the
		// edge, so the raised rim there catches light and a groove just inside it holds shade.
		float inside = textureLod(icon, UV, 4.0).a;
		float rim_band = 1.0 - smoothstep(0.55, 0.9, inside);
		float groove = smoothstep(0.55, 0.8, inside) * (1.0 - smoothstep(0.85, 0.97, inside));
		c = COLOR.rgb * (1.6 + 0.8 * rim_band - 0.35 * groove);
	}
	vec3 n = normalize(NORMAL);
	if (dot(n, VIEW) < 0.0) {
		n = -n;
	}
	vec3 l = normalize(key_dir);
	float hi = max(c.r, max(c.g, c.b));
	float sat = (hi - min(c.r, min(c.g, c.b))) / max(hi, 0.01);
	float metal = smoothstep(0.3, 0.7, hi) * (1.0 - smoothstep(0.12, 0.38, sat)) * COLOR.a;
	float rim = pow(1.0 - clamp(n.z, 0.0, 1.0), 3.0);
	if (stage < 0.5) {
		float key = max(dot(n, l), 0.0);
		float fill = max(dot(n, normalize(vec3(0.7, -0.3, 0.5))), 0.0);
		float spec = pow(max(dot(n, normalize(l + vec3(0.0, 0.0, 1.0))), 0.0), mix(20.0, 48.0, metal)) * mix(0.14, 0.5, metal);
		float sky = mix(0.8, 1.18, smoothstep(-0.5, 0.7, n.y));
		vec3 lit = c * (0.6 + 0.48 * key + 0.1 * fill) * mix(1.0, sky, metal);
		ALBEDO = lit + vec3(spec) - c * 0.22 * rim;
	} else {
		vec3 key_c = balanced(key_color) * key_energy * flame;
		vec3 room = balanced(ambient_color);
		// The icon is already painted lit, so the room's light shapes it relative to a face turned to
		// the camera: that face keeps its painted value, faces turned from the key darken, faces into
		// it brighten, and the lights' (white-balanced) colour falls on it as on the body.
		float facing = max(dot(stage_light(vec3(0.0, 0.0, 1.0), l, key_c, room), LUMA), 0.05);
		vec3 shaping = clamp(stage_light(n, l, key_c, room) / facing, vec3(0.2), vec3(1.8));
		vec3 lit = c * shaping;
		// Steel gleams where the key reflects to the viewer and mirrors the room (light above, floor
		// below); other paint keeps a dull sheen. Both follow the key's real strength.
		float key_rel = dot(key_c, LUMA) / facing;
		float spec = pow(max(dot(n, normalize(l + vec3(0.0, 0.0, 1.0))), 0.0), mix(16.0, 48.0, metal)) * mix(0.06, 0.45, metal);
		vec3 r = reflect(vec3(0.0, 0.0, -1.0), n);
		float env = mix(0.15, 0.7, smoothstep(-0.4, 0.8, r.y)) / facing * dot(room, LUMA);
		lit += vec3(spec * key_rel * spec_energy * 0.5) + c * metal * env * env_energy;
		// The edge turned away from the camera darkens like a bevel and catches the room's second light.
		lit += balanced(rim_color) * rim * rim_energy * 0.12 - c * 0.15 * rim;
		lit = max(lit, vec3(0.0)) * gain;
		float y = dot(lit, LUMA);
		float y_out = y < 0.7 ? y : 0.7 + 0.3 * (1.0 - exp(-(y - 0.7) / 0.3));
		ALBEDO = min(lit * y_out / max(y, 0.0001), vec3(1.0));
	}
}
