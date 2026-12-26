shader_type spatial;
render_mode unshaded, cull_back;

// The look's body as it stands in a lit room (HeroActor3D.set_stage_light). Unshaded, with no Light3D:
// the Compatibility renderer pays only this arithmetic per fragment. Everything is in view space, so
// "left" is the screen's left. Colours arrive as plain vec3 (HeroActor3D passes them unconverted) and act
// as linear light, so they carry no source_color hint.
// The baked albedo is the look's true colour (blackened steel, brass trim, dyed cloth) painted dark for the
// unlit fights, so it is treated as a surface, not a finished picture: a hemisphere of room light, the key
// lamp and a soft fill from the viewer's side light it, the lamp's highlight and the room's reflection make
// the metal-like texels (unsaturated steel, brass) gleam, and the sum is exposed by `exposure` stops.
// Colour stays the paint's own: every light is white-balanced (its hue kept only at light_tint strength,
// its brightness kept whole), and the highlight shoulder compresses luminance, not each channel, so
// neither a warm room nor a hot highlight shifts the figure's hue.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec4 albedo : source_color = vec4(1.0);
// Direction the key light comes FROM, view space (x right, y up, z toward the camera).
uniform vec3 key_dir = vec3(-0.55, 0.45, 0.7);
uniform vec3 key_color = vec3(1.0, 0.72, 0.45);
uniform float key_energy : hint_range(0.0, 4.0) = 0.6;
// The room's own light on everything the key does not reach: full from above, a darker floor bounce below.
uniform vec3 ambient_color = vec3(0.88, 0.86, 0.84);
// The edge on the side away from the key catches the other light of the room (a window, the fog).
uniform vec3 rim_color = vec3(0.6, 0.72, 0.9);
uniform float rim_energy : hint_range(0.0, 3.0) = 0.5;
// The floor bounces less light onto the shins than the walls do onto the chest.
uniform float floor_y = 0.0;
uniform float foot_shade : hint_range(0.0, 1.0) = 0.3;
uniform float foot_height = 0.55;
// The same living flame as the room's lamps (HideoutStage._process): two slow waves and a fast jitter.
uniform float flicker : hint_range(0.0, 1.0) = 0.0;
// Stops of exposure on the summed light. The summed room light alone already lifts the dark paint, so
// the painted rooms stay a little under it; the small map figure (DungeonFloorView) takes a little over.
uniform float exposure : hint_range(-2.0, 4.0) = -0.4;
// Ambient light in the room's colour from just above the viewer, so the front of the figure never
// sinks below the room even far from every lamp.
uniform float fill_energy : hint_range(0.0, 2.0) = 0.12;
// The key's highlight and the room's reflection on metal-like texels.
uniform float spec_energy : hint_range(0.0, 4.0) = 2.0;
uniform float env_energy : hint_range(0.0, 2.0) = 0.1;
// How much of the lights' hue reaches the figure (0 = white light of the same brightness).
uniform float light_tint : hint_range(0.0, 1.0) = 0.15;

// The flame's waver is the same for the whole figure: computed per vertex, not per pixel.
varying float flame;

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

// A light's colour at the figure: its own brightness, its hue only at light_tint strength.
vec3 balanced(vec3 c) {
	float y = dot(c, LUMA);
	return y * mix(vec3(1.0), c / max(y, 0.001), light_tint);
}

void vertex() {
	flame = 1.0 - flicker * 0.35 * (0.5 + 0.30 * sin(TIME * 7.3) + 0.15 * sin(TIME * 13.1 + 1.7) + 0.05 * sin(TIME * 31.0));
}

void fragment() {
	vec3 base = (texture(albedo_tex, UV) * albedo).rgb;
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	vec3 l = normalize(key_dir);
	vec3 key_c = balanced(key_color) * key_energy * flame;
	vec3 room = balanced(ambient_color);
	// Material from the paint, judged in its gamma-encoded values: only near-neutral texels gleam as metal
	// (steel, iron). Skin, fur, leather and brass are as saturated as dye (about 0.3-0.45 here) and keep a
	// dull dielectric sheen, so a bare arm never reads as polished plastic; violet cloth (blue over
	// green) is excluded by hue as well. The painted crevices (dark values) never gleam.
	vec3 paint = sqrt(base);
	float hi = max(paint.r, max(paint.g, paint.b));
	float sat = (hi - min(paint.r, min(paint.g, paint.b))) / max(hi, 0.02);
	float metal = (1.0 - smoothstep(0.14, 0.3, sat)) * (1.0 - smoothstep(0.0, 0.05, paint.b - paint.g));
	float gleam = smoothstep(0.06, 0.3, dot(paint, LUMA));
	// Diffuse: hemisphere ambient (a darker floor bounce below), wrapped key, viewer fill.
	vec3 amb = room * mix(0.35, 1.0, n.y * 0.5 + 0.5);
	float wrap = max((dot(n, l) + 0.3) / 1.3, 0.0);
	vec3 fill = room * fill_energy * max(dot(n, normalize(vec3(0.15, 0.4, 1.0))), 0.0);
	vec3 c = base * (amb + key_c * wrap * wrap + fill);
	// A metal tints its highlight a little by its own colour; everything else keeps a white, dull sheen.
	vec3 own = base / max(max(base.r, max(base.g, base.b)), 0.01);
	vec3 tint = mix(vec3(1.0), own, 0.4 * metal);
	float spec = pow(max(dot(n, normalize(l + v)), 0.0), mix(10.0, 40.0, metal)) * mix(0.03, 0.4, metal) * gleam;
	vec3 r = reflect(-v, n);
	vec3 env = room * mix(0.12, 0.6, smoothstep(-0.4, 0.8, r.y)) + key_c * pow(max(dot(r, l), 0.0), 5.0);
	float fresnel = mix(0.3, 1.0, pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.0));
	c += tint * (key_c * spec * spec_energy + env * env_energy * metal * gleam * fresnel * 0.3);
	// A side lamp lights one flank and leaves the other edge to the room's second light; a lamp straight
	// behind (on the back wall) outlines both.
	float sided = clamp(abs(l.x) * 2.0, 0.0, 1.0);
	float rim = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0) * mix(1.0, smoothstep(-0.2, 0.6, -n.x * sign(l.x)), sided);
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float lift = smoothstep(0.0, foot_height, world.y - floor_y);
	c *= mix(1.0 - foot_shade, 1.0, lift);
	c += balanced(rim_color) * rim * rim_energy * (0.35 + 0.65 * lift) * 0.12;
	c *= exp2(exposure);
	// The exposure lift and the white highlights thin the dye: cloth gets its colourfulness back (a
	// grader's saturation hold after a lift); metal keeps the neutral gleam.
	float y_lit = dot(c, LUMA);
	c = max(vec3(y_lit) + (c - vec3(y_lit)) * mix(1.15, 1.0, metal), vec3(0.0));
	// Soft shoulder on luminance: a hot highlight rolls toward white at the paint's own hue.
	float y = dot(c, LUMA);
	float y_out = y < 0.7 ? y : 0.7 + 0.3 * (1.0 - exp(-(y - 0.7) / 0.3));
	c *= y_out / max(y, 0.0001);
	ALBEDO = min(c, vec3(1.0));
}
