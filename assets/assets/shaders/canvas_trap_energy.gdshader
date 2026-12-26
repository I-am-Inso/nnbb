shader_type canvas_item;
render_mode unshaded, blend_mix;
#include "res://assets/shaders/dungeon_fog_sampling.gdshaderinc"

group_uniforms admission;
uniform sampler2D floor_mask : hint_default_black, filter_nearest, repeat_disable;
uniform vec2 grid_size = vec2(1.0);
uniform vec4 world_rect = vec4(0.0, 0.0, 72.0, 72.0);
uniform sampler2D source_mask : hint_default_white, filter_nearest, repeat_disable;
uniform bool use_source_mask = false;
uniform sampler2D fog_mask : hint_default_black, filter_linear, repeat_disable;
uniform float fog_phase = 1.0;
group_uniforms;
group_uniforms energy;
// ImageGen 4x4 sheet: flames, lightning, fireballs, then ripple/beam/ice/poison.
uniform sampler2D energy_atlas : source_color, filter_linear, repeat_disable;
// 0 mechanical warning, 1 floor jets, 2 discharge, 3 projectile, 4 pulse, 5 beam.
uniform int effect_kind = 0;
uniform vec4 energy_color : source_color = vec4(1.0, 0.32, 0.045, 1.0);
uniform float local_time = 0.0;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float warning : hint_range(0.0, 1.0) = 0.0;
uniform float recovery : hint_range(0.0, 1.0) = 0.0;
uniform vec2 cell_count = vec2(1.0);
uniform vec2 plate_count = vec2(1.0);
uniform float radius = 0.0;
uniform float max_radius = 0.0;
uniform float thickness = 0.1;
uniform float angle = 0.0;
uniform bool vertical = false;
uniform int projectile_kind = 0;
uniform float projectile_radius = 0.25;
group_uniforms;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

vec4 painted(vec2 uv, vec2 cell) {
    // Most flame sockets do not cover this fragment; avoid both atlas samples there.
    if (any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) return vec4(0.0);
    // Stay inside one atlas cell; edge fading also removes truncated strips at the seam.
    float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
    float seam = smoothstep(0.0, 0.025, min(uv.x, 1.0 - uv.x));
    vec4 art = texture(energy_atlas, (cell + clamp(uv, vec2(0.008), vec2(0.992))) * 0.25);
    art.a *= inside * seam;
    return art;
}

vec4 animated_paint(vec2 uv, float row, float clock) {
    float frame = floor(clock);
    float blend = smoothstep(0.20, 0.80, fract(clock));
    vec4 first = painted(uv, vec2(mod(frame, 4.0), row));
    vec4 next = painted(uv, vec2(mod(frame + 1.0, 4.0), row));
    // Premultiplied interpolation retains dark painted edges between unequal silhouettes.
    vec4 result = mix(vec4(first.rgb * first.a, first.a), vec4(next.rgb * next.a, next.a), blend);
    result.rgb /= max(result.a, 0.001);
    return result;
}

void fragment() {
    if (strength == 0.0 && warning == 0.0 && recovery == 0.0) discard;
    vec2 p = (UV - vec2(0.5)) * cell_count;
    if (effect_kind == 4) {
        float current_radius = warning > 0.0 ? max_radius : radius;
        // The annulus has exactly zero alpha outside its unchanged collision-width fade.
        if (abs(length(p) - current_radius) >= thickness * 0.50) discard;
    }
    vec2 world = world_rect.xy + UV * world_rect.zw;
    vec2 tile = floor(world / 72.0);
    if (any(lessThan(tile, vec2(0.0))) || any(greaterThanEqual(tile, grid_size))) discard;
    float admission = texture(floor_mask, (tile + vec2(0.5)) / grid_size).r;
    if (use_source_mask) admission *= texture(source_mask, (tile + vec2(0.5)) / grid_size).r;
    if (admission <= 0.001) discard;
    vec4 fog = sample_dungeon_fog(fog_mask, world / (72.0 * grid_size), grid_size);
    float cover = clamp(mix(fog.r, fog.g, fog_phase), 0.0, 1.0);
    // Fully covered energy has exactly zero final alpha; preserve every partial-fog fragment.
    if (cover >= 1.0) discard;
    float t = local_time;
    float edge = min(min(UV.x, 1.0 - UV.x) * cell_count.x, min(UV.y, 1.0 - UV.y) * cell_count.y);
    vec4 art = vec4(energy_color.rgb, 0.0);
    if (effect_kind == 0 && warning > 0.0) {
        // Four amber socket rings announce the rising spikes before any damaging extension.
        vec2 local = fract(UV * plate_count) - vec2(0.5);
        float sockets = 0.0;
        for (int x = 0; x < 2; x++) {
            for (int y = 0; y < 2; y++) {
                float distance = length(local - vec2(float(x) * 0.40 - 0.20, float(y) * 0.40 - 0.20));
                sockets = max(sockets, (1.0 - smoothstep(0.075, 0.115, distance)) * smoothstep(0.035, 0.065, distance));
            }
        }
        art = vec4(1.0, 0.48, 0.08, sockets * warning * (0.65 + 0.25 * sin(t * 22.0)));
    }
    if (effect_kind == 1) {
        vec2 plate = floor(UV * plate_count);
        vec2 local = fract(UV * plate_count) - vec2(0.5);
        // Narrow tongues rise from the registered slots; the top row stays within its physical plate.
        for (int column = 0; column < 3; column++) {
            for (int row = 0; row < 3; row++) {
                vec2 socket = vec2(float(column - 1) * 0.258, float(row - 1) * 0.247);
                // Conservative bounds contain both the leaning painted plume and its vent heat.
                if (abs(local.x - socket.x) > 0.28 || local.y > socket.y + 0.05 || local.y < socket.y - 0.36) continue;
                float seed = hash(plate * 5.0 + vec2(float(column + 4), float(row)));
                float breath = sin(t * (5.0 + seed * 3.0) + seed * 29.0);
                float row_height = row == 0 ? 0.25 : 0.34;
                float height = mix(0.08, row_height + seed * 0.025, strength) * (0.93 + breath * 0.07);
                float width = 0.27 + 0.045 * hash(vec2(seed * 17.0, 4.0));
                float tip = clamp((socket.y - local.y) / height, 0.0, 1.0);
                float lean = (seed - 0.5) * 0.14 + sin(t * 2.1 + seed * 23.0) * 0.035;
                vec2 uv = vec2((local.x - socket.x - lean * tip * tip) / width + 0.5, (local.y - socket.y) / height + 0.95);
                uv.x += sin(uv.y * 8.0 - t * 5.0 + seed * 17.0) * 0.025 * tip;
                vec4 jet = animated_paint(uv, 0.0, t * (6.0 + seed * 2.0) + seed * 4.0);
                // Raise painted opaque fuel shoulders at play scale; transparent smoke and alpha stay authored.
                float luminance = dot(jet.rgb, vec3(0.2126, 0.7152, 0.0722));
                float fuel = smoothstep(0.18, 0.70, jet.a) * (1.0 - smoothstep(0.18, 0.62, luminance));
                jet.rgb += vec3(0.30, 0.085, 0.006) * fuel;
                // Telegraph heat remains in each slot, instead of showing the full active plume early.
                jet.a *= smoothstep(0.0, 0.18, strength);
                if (jet.a > art.a) art = jet;
                vec2 vent = (local - socket) / vec2(0.115, 0.044);
                float heat = max(0.0, 1.0 - dot(vent, vent));
                float heat_power = max(strength * 0.28, max(warning * 0.42, recovery * 0.38));
                float heat_alpha = heat * heat * heat_power * (0.82 + breath * 0.12);
                if (heat_alpha > art.a) art = vec4(mix(vec3(0.65, 0.19, 0.035), vec3(1.0, 0.50, 0.10), strength), heat_alpha);
            }
        }
    } else if (effect_kind == 2) {
        vec2 q = vertical ? p.yx : p;
        vec2 extent = vertical ? cell_count.yx : cell_count;
        // Two continuous forked strokes leave the central coil and bridge the full hazard lane.
        vec2 uv = vec2(0.085 + abs(q.x) / max(extent.x * 0.5, 0.01) * 0.83,
            0.54 + q.y / max(extent.y, 0.01) * 0.62);
        uv.y += sin(q.x * 5.0 + floor(t * 15.0)) * 0.018;
        art = animated_paint(uv, 1.0, t * 14.0);
        art.rgb *= 1.35;
        art.a = pow(art.a, 0.78) * (0.88 + 0.12 * sin(t * 39.0));
        // Stagger painted forks from the main discharge to both lethal edges, without a solid rim.
        float bank = q.y < 0.0 ? -1.0 : 1.0;
        float spacing = 1.08 + bank * 0.11;
        float stagger = bank < 0.0 ? 0.23 : 0.67;
        float sector = floor((q.x + extent.x * 0.5) / spacing + stagger);
        float seed = hash(vec2(sector, bank * 7.0));
        float root = (sector + 0.5 - stagger) * spacing - extent.x * 0.5;
        float reach = abs(q.y) / max(extent.y * 0.5, 0.01);
        float lean = (seed - 0.5) * 0.46;
        float taper = mix(0.82, 0.44 + seed * 0.10, reach);
        vec2 branch_uv = vec2(0.10 + reach * 0.79,
            0.54 + (q.x - root - lean * reach) / taper * 0.46);
        vec4 branch = animated_paint(branch_uv, 1.0, t * (11.0 + seed * 3.0) + seed * 4.0);
        branch.rgb *= 1.20;
        branch.a = pow(branch.a, 0.80) * (0.62 + 0.16 * sin(t * 17.0 + seed * 31.0));
        if (branch.a > art.a) art = branch;
        if (warning > 0.0) art.a *= 0.55 + 0.12 * sin(t * 6.0);
    } else if (effect_kind == 3) {
        float c = cos(angle), s = sin(angle);
        vec2 q = mat2(vec2(c, -s), vec2(s, c)) * p;
        if (projectile_kind == 0) {
            // Register the round molten head at the projectile center, with painted tail behind it.
            vec2 uv = q / max(projectile_radius * vec2(5.6, 5.2), vec2(0.12)) + vec2(0.78, 0.45);
            uv.y += sin(uv.x * 14.0 - t * 14.0) * 0.018;
            art = animated_paint(uv, 2.0, t * 10.0);
            art.rgb *= 1.18;
            art.a = pow(art.a, 0.85);
        } else {
            // The physical arrow is an upper layer; this art only coats its shaft and tip.
            // The dart aura quad is twice the arrow span, so the coat maps onto its central half.
            if (projectile_kind <= 4) {
                vec2 uv = q / max(cell_count * 0.5, vec2(0.01)) + vec2(0.5);
                uv.y += sin(uv.x * 16.0 - t * 15.0) * 0.018;
                if (projectile_kind == 1) {
                    art = animated_paint(vec2(uv.x, (uv.y - 0.5) * 2.4 + 0.5), 2.0, t * 10.0);
                } else if (projectile_kind == 4) {
                    art = animated_paint(vec2(uv.x, (uv.y - 0.5) * 2.0 + 0.5), 1.0, t * 16.0);
                } else {
                    art = painted(uv, vec2(projectile_kind == 3 ? 3.0 : 2.0, 3.0));
                    art.a *= 0.82 + sin(t * 8.0 + uv.x * 17.0) * 0.12;
                }
                art.rgb = mix(energy_color.rgb * 0.60, min(energy_color.rgb * 1.4 + vec3(0.12), vec3(1.0)), dot(art.rgb, vec3(0.333)));
                // The brighter painted shaft stays above a restrained elemental coat.
                art.a *= 0.42;
            }
            // A fading wake trails behind the fletching, past the arrow's own half span (flight is +q.x).
            float behind = -q.x / max(cell_count.x * 0.25, 0.01);
            float spread = 0.03 + max(behind - 0.8, 0.0) * 0.05;
            float wake = smoothstep(0.75, 0.95, behind) * (1.0 - smoothstep(1.3, 1.95, behind)) * exp(-(q.y * q.y) / (spread * spread));
            vec3 wake_color = projectile_kind == 5 ? vec3(0.95, 0.88, 0.74) : min(energy_color.rgb * 1.3 + vec3(0.15), vec3(1.0));
            if (wake * 0.55 > art.a) art = vec4(wake_color, wake * 0.55);
        }
    } else if (effect_kind == 4) {
        float r = length(p);
        float current_radius = warning > 0.0 ? max_radius : radius;
        float polar = atan(p.y, p.x) / 6.2831853;
        // Stretch only the painted violet body (atlas y 0.425–0.525) across the unchanged collision annulus.
        vec2 uv = vec2(0.12 + fract(polar * max(current_radius * 1.5, 3.0) - t * 0.35) * 0.74, 0.475 + (r - current_radius) / max(thickness, 0.1) * 0.10);
        art = painted(uv, vec2(0.0, 3.0));
        art.rgb *= 1.55;
        art.a = pow(art.a, 0.70) * (1.0 - smoothstep(thickness * 0.40, thickness * 0.50, abs(r - current_radius)));
        if (warning > 0.0) art.a *= 0.32 + 0.10 * sin(t * 8.0);
    } else if (effect_kind == 5) {
        vec2 q = vertical ? p.yx : p;
        vec2 extent = vertical ? cell_count.yx : cell_count;
        float curl = sin(q.x * 5.0 - t * 8.0) * 0.025;
        // A finite unbroken painted lane contrasts with discrete arrows and the expanding pulse.
        vec2 uv = vec2(0.065 + (q.x / max(extent.x, 0.01) + 0.5) * 0.87,
            0.46 + q.y / max(thickness, 0.1) * 0.25 + curl * 0.25);
        art = painted(uv, vec2(1.0, 3.0));
        art.rgb *= 1.40;
        art.a = pow(art.a, 0.75) * (0.88 + sin(q.x * 18.0 - t * 24.0) * 0.12);
    }
    float power = max(strength, recovery * 0.30);
    if (effect_kind == 0 && warning > 0.0) power = 1.0;
    if (effect_kind == 1) power = max(power, warning * 0.75);
    if (effect_kind == 4 && warning > 0.0) power = 1.0;
    if (effect_kind == 2 && warning > 0.0) power = 1.0;
    art.a *= power;
    // Sparse edge scratches announce the authoritative footprint without covering its floor.
    float border = (1.0 - smoothstep(0.016, 0.035, edge)) * smoothstep(0.0, 0.008, edge);
    float ticks = step(0.68, sin((p.x + p.y) * 19.0 - t * 4.0));
    float tell = border * ticks * warning * (0.30 + 0.12 * sin(t * 9.0));
    if (effect_kind != 4 && effect_kind != 2 && tell > art.a) art = vec4(energy_color.rgb, tell);
    art.rgb *= 1.0 - cover * 0.90;
    art.a *= admission * (1.0 - cover) * smoothstep(0.0, 0.018, edge);
    COLOR = art;
}
