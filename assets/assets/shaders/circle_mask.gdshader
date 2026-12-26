// Circular alpha mask for Control-rendered TextureRect.
// Produces a circle from a square sprite: fully opaque inside radius 0.5 of UV,
// soft 2-pixel edge falloff to avoid aliasing.
shader_type canvas_item;

void fragment() {
    vec2 uv = UV - vec2(0.5);
    float dist = length(uv);
    // Edge softness: anti-aliased border (~2 UV units = ~1-2px at 130px widget).
    float alpha = 1.0 - smoothstep(0.49, 0.5, dist);
    // COLOR already carries the inherited modulate, so a fading parent fades the face with it.
    COLOR.a *= alpha;
}
