shader_type spatial;
render_mode unshaded;
// A monitor drawing wobbly readings that crawl sideways.

uniform vec3 paint : source_color = vec3(0.2, 1.0, 0.6);
uniform float seed = 0.0;
// 0 is a heartbeat, 1 is a wave, 2 is a bar chart.
uniform int kind = 0;

void fragment() {
	vec2 at = UV;
	float x = at.x * 3.0 + TIME * 0.5 + seed;
	float line = 0.5;
	if (kind == 0) {
		float beat = fract(x) - 0.5;
		line += 0.32 * exp(-900.0 * beat * beat) - 0.18 * exp(-700.0 * (beat - 0.07) * (beat - 0.07));
	} else if (kind == 1) {
		line += 0.16 * sin(x * 9.0) * sin(x * 1.7) + 0.07 * sin(x * 23.0);
	}
	float glow = kind == 2 ? 0.0 : 0.012 / (abs(1.0 - at.y - line) + 0.012);
	if (kind == 2) {
		float bar = floor(at.x * 12.0);
		float height = 0.45 + 0.35 * sin(TIME * (0.6 + 0.17 * bar) + bar * 2.1 + seed);
		glow = step(1.0 - at.y, height) * step(0.18, fract(at.x * 12.0)) * step(0.2, fract(at.y * 14.0));
	}
	vec2 lines = step(vec2(0.96, 0.94), fract(at * vec2(12.0, 8.0)));
	float frame = step(0.485, max(abs(at.x - 0.5), abs(at.y - 0.5)));
	ALBEDO = mix(vec3(0.01, 0.035, 0.05) + paint * (0.12 * max(lines.x, lines.y) + glow), vec3(0.12, 0.13, 0.16), frame);
}
