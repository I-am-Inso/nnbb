shader_type canvas_item;
// A slow light catches the metal lettering now and then. enabled 0 for reduced motion.

uniform float period = 7.5;
uniform float enabled = 1.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float pos = fract(TIME / period) * 6.0 - 1.0;
	float band = (UV.x + UV.y * 0.55) * 0.66;
	float glint = smoothstep(0.08, 0.0, abs(band - pos)) * enabled;
	float metal = smoothstep(0.22, 0.65, dot(tex.rgb, vec3(0.333)));
	COLOR = tex * tint;
	COLOR.rgb += vec3(1.0, 0.86, 0.58) * glint * metal * 0.95 * tex.a * tint.a;
}
