shader_type canvas_item;

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float skin_grade : hint_range(0.0, 1.0) = 0.0;
uniform float silhouette_amount : hint_range(0.0, 1.0) = 0.0;
uniform float silhouette_detail : hint_range(0.0, 1.0) = 0.0;
uniform vec4 silhouette_detail_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 hit_color : source_color = vec4(0.92, 0.85, 0.69, 1.0);
varying vec4 item_color;

void vertex() {
	item_color = COLOR;
}

void fragment() {
	vec4 painted = texture(TEXTURE, UV);
	float paint_light = dot(painted.rgb, vec3(0.2126, 0.7152, 0.0722));
	if (skin_grade > 0.0) {
		// Lower washed highlights and deepen half-tones without changing hue or alpha.
		float graded_light = paint_light * (1.0 - 0.28 * (1.0 - smoothstep(0.10, 0.54, paint_light)))
			- 0.31 * max(paint_light - 0.50, 0.0);
		painted.rgb *= mix(1.0, graded_light / max(paint_light, 0.0001), skin_grade);
	}
	vec4 col = painted * item_color;
	float neighbour_alpha = min(min(texture(TEXTURE, UV + vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a,
		texture(TEXTURE, UV - vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a),
		min(texture(TEXTURE, UV + vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a,
		texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a));
	float edge = max(0.0, col.a - neighbour_alpha);
	// Add a readable glint while retaining the painted material and alpha.
	col.rgb += hit_color.rgb * flash_amount * (0.38 + 0.22 * edge) * col.a;
	float etch = (smoothstep(0.15, 0.55, paint_light) * 0.65 + edge * 0.35) * silhouette_detail;
	vec3 silhouette = mix(hit_color.rgb, silhouette_detail_color.rgb, etch);
	col.rgb = mix(col.rgb, silhouette, silhouette_amount);
	COLOR = col;
}
