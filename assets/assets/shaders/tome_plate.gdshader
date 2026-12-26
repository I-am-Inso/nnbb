shader_type canvas_item;
// An engraving that wakes into paint. The scene and its actor share one reveal front in plate space.

uniform bool scene = true;
uniform vec2 plate_size = vec2(590.0, 640.0);
uniform vec2 plate_origin = vec2(0.0);
uniform vec2 cover_offset = vec2(0.0);
uniform vec2 cover_scale = vec2(1.0);
uniform float reveal : hint_range(0.0, 1.0) = 1.0;
uniform vec4 accent : source_color = vec4(0.0);
uniform float alive = 1.0;
uniform sampler2D grain : filter_linear, repeat_enable;

varying vec2 v_plate;
varying vec4 v_tint;

void vertex() {
	v_tint = COLOR;
	v_plate = scene ? UV : ((MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy - plate_origin) / plate_size;
	if (!scene) {
		// Feet stay planted; the silhouette rises with each breath.
		VERTEX.y -= alive * sin(TIME * 1.7) * max(0.0, 0.895 - v_plate.y) * plate_size.y * 0.007;
	}
}

void fragment() {
	vec2 uv = scene ? cover_offset + UV * cover_scale : UV;
	vec4 paint = texture(TEXTURE, uv) * v_tint;
	float n = texture(grain, v_plate * vec2(1.1, 1.2)).r;
	float fine = texture(grain, v_plate * vec2(5.0, 5.6) + 0.37).r;
	if (scene) {
		float body = exp(-dot((v_plate - vec2(0.5, 0.52)) * vec2(2.3, 1.75), (v_plate - vec2(0.5, 0.52)) * vec2(2.3, 1.75)));
		paint.rgb += accent.rgb * accent.a * body * 0.20;
		float flame = sin(TIME * 7.3) * 0.5 + sin(TIME * 12.1 + 1.7) * 0.3 + sin(TIME * 3.1) * 0.4;
		paint.rgb *= 1.0 + alive * flame * 0.05;
		vec2 edge = min(v_plate, 1.0 - v_plate) * plate_size;
		float worn = min(edge.x, edge.y) - 6.0 - 20.0 * n - 7.0 * fine;
		paint.a *= smoothstep(-2.0, 9.0, worn);
		paint.rgb *= mix(0.42, 1.0, smoothstep(0.0, 64.0, worn));
		float pool = exp(-dot((v_plate - vec2(0.5, 0.895)) * vec2(4.4, 26.0), (v_plate - vec2(0.5, 0.895)) * vec2(4.4, 26.0)));
		paint.rgb *= 1.0 - pool * 0.55;
	}
	else {
		// A reaching weapon dissolves into the worn edge instead of ending in a straight cut.
		float reach_edge = min(v_plate.x, 1.0 - v_plate.x) * plate_size.x - 4.0 - 14.0 * n;
		paint.a *= smoothstep(-2.0, 12.0, reach_edge);
	}
	float luma = dot(paint.rgb, vec3(0.30, 0.59, 0.11));
	float hatch = smoothstep(0.34, 0.66, fract((v_plate.x * plate_size.x + v_plate.y * plate_size.y) / 5.0)) ;
	float line = smoothstep(0.02, 0.62, luma + (fine - 0.5) * 0.16);
	vec3 ink = mix(vec3(0.075, 0.048, 0.030), vec3(0.46, 0.34, 0.21), line) * mix(0.72 + 0.28 * hatch, 1.0, smoothstep(0.20, 0.45, luma));
	float reach = distance(v_plate * vec2(plate_size.x / plate_size.y, 1.0), vec2(0.5 * plate_size.x / plate_size.y, 0.78)) + (n - 0.5) * 0.34;
	float front = mix(-0.30, 1.45, reveal);
	float waking = 1.0 - smoothstep(front - 0.10, front + 0.02, reach);
	float rim = (reach - front) * 15.0;
	float glow = exp(-rim * rim) * step(0.001, reveal) * (1.0 - smoothstep(0.86, 1.0, reveal));
	vec3 color = mix(ink, paint.rgb, waking) + mix(vec3(1.0, 0.56, 0.20), accent.rgb * vec3(0.62, 0.72, 0.95), accent.a * 0.8) * glow * (scene ? 0.75 : 0.95);
	COLOR = vec4(color, paint.a);
}
