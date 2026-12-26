shader_type canvas_item;
render_mode unshaded, blend_mul;

void fragment() {
	// Multiply blending ignores alpha, so alpha lifts the veil toward neutral white instead.
	COLOR = vec4(mix(vec3(1.0), COLOR.rgb, COLOR.a), 1.0);
}
