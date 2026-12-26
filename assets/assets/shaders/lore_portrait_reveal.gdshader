shader_type canvas_item;
render_mode unshaded, blend_mix;

group_uniforms lore_portrait;
uniform float local_time = 0.0;
uniform float silhouette : hint_range(0.0, 1.0) = 0.0;
uniform float portrait_visibility : hint_range(0.0, 1.0) = 0.0;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float darken : hint_range(0.0, 1.0) = 0.0;
uniform bool quiet = false;
uniform vec2 portrait_texel = vec2(0.001);
uniform vec4 rim_color : source_color = vec4(1.0, 0.88, 0.63, 1.0);
group_uniforms;
varying vec4 vertex_tint;

void vertex() {
	vertex_tint = COLOR;
}

float grain(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 hashes = fract(sin(vec4(dot(cell, vec2(127.1, 311.7)), dot(cell + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(cell + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(cell + vec2(1.0), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(hashes.x, hashes.y, f.x), mix(hashes.z, hashes.w, f.x), f.y);
}

void fragment() {
	vec4 painted = texture(TEXTURE, UV);
	vec2 offset = portrait_texel * 3.0;
	float surround = max(max(texture(TEXTURE, UV + vec2(offset.x, 0.0)).a, texture(TEXTURE, UV - vec2(offset.x, 0.0)).a), max(texture(TEXTURE, UV + vec2(0.0, offset.y)).a, texture(TEXTURE, UV - vec2(0.0, offset.y)).a));
	float rim = max(surround - painted.a, 0.0);
	// A static erosion field makes seeking/reduced-motion transitions stable.
	float noise = grain(UV * vec2(35.0, 49.0)) * 0.6 + grain(UV * vec2(83.0, 117.0)) * 0.4;
	float threshold = dissolve * 1.25 - 0.12;
	float surviving = smoothstep(threshold, threshold + 0.075, noise + (1.0 - UV.y) * 0.1);
	surviving *= 1.0 - step(0.999, dissolve);
	float ember = (1.0 - smoothstep(threshold + 0.075, threshold + 0.13, noise)) * surviving * step(0.001, dissolve);
	float appearance = max(silhouette, portrait_visibility);
	if (quiet) {
		appearance *= smoothstep(3.5, 4.15, local_time);
	}
	float white_phase = silhouette * (1.0 - portrait_visibility);
	vec3 ivory = mix(vec3(0.98, 0.91, 0.72), vec3(1.0, 0.99, 0.94), UV.y);
	ivory *= quiet ? 0.76 : 1.0;
	vec3 rgb = mix(painted.rgb, ivory, white_phase);
	rgb *= 1.0 - darken * 0.88;
	rgb += rim_color.rgb * (rim * 0.9 + ember * 0.52) * (1.0 - darken * 0.65);
	// Feather source boundaries also protects opaque environment portraits from hard edges.
	vec2 edge = min(UV, vec2(1.0) - UV);
	float feather = smoothstep(0.0, 0.05, min(edge.x, edge.y));
	float alpha = max(painted.a, rim * 0.8) * surviving * appearance * feather;
	COLOR = vec4(rgb, alpha) * vertex_tint;
}
