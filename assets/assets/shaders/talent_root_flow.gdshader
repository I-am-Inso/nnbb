shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float length_px = 100.0;
uniform float clock = 0.0;
uniform float reveal : hint_range(0.0, 1.0) = 1.0;
uniform float phase = 0.0;
uniform bool reduced_motion = false;
uniform bool reduced_flashes = false;
uniform float reset_charge = 0.0;

void fragment() {
	float x = UV.x;
	float envelope = sin(x * 3.14159265);
	float curve = envelope * 5.0;
	float y = (UV.y - 0.5) * 40.0 - curve;
	float t = reduced_motion ? 0.0 : clock;
	float fine = sin(x * 12.0 - t * 2.4 + phase) * envelope * 0.28;
	float d = abs(y - fine);
	float width = max(0.85, fwidth(y) * 0.55);
	float core = exp(-pow(d / width, 2.0));
	float halo = exp(-d * 0.28);
	float packet_pos = fract(t * 0.42 + phase);
	float packet = exp(-pow((x - packet_pos) / 0.105, 2.0));
	packet *= smoothstep(0.0, 0.09, x) * smoothstep(0.0, 0.09, 1.0 - x);
	if (reduced_motion) { packet = 0.0; }
	float head = exp(-pow((x - reveal) * length_px / 8.0, 2.0));
	head *= (1.0 - step(0.999, reveal));
	float visible = 1.0 - smoothstep(reveal, reveal + 0.025, x);
	visible *= smoothstep(0.0, 0.035, x);
	float filament = exp(-pow((y - sin(x * 10.0 - t * 3.0 + phase) * envelope * 1.5) / width, 2.0));
	vec3 gold = vec3(1.0, 0.76, 0.25);
	vec3 ivory = vec3(1.0, 0.96, 0.70);
	vec3 light = gold * (halo * 0.20 + filament * 0.12 + core * 0.83) + ivory * core * 0.30;
	light += ivory * (core * packet * 0.85 + head * (core + halo * 0.45));
	float gain = reduced_flashes ? 0.62 : 1.0;
	light += reset_charge * (gold * exp(-d * 0.15) * 0.75 + ivory * core);
	COLOR = vec4(light * visible * gain, 1.0);
}
