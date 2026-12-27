shader_type spatial;
// Mown grass with the lines of a pitch painted on it.

uniform vec2 half_size = vec2(30.0, 46.0);
uniform float goal_half = 8.0;
uniform vec3 first : source_color;
uniform vec3 second : source_color;
uniform vec3 grass : source_color = vec3(0.27, 0.55, 0.24);

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float line(float distance, float blur) {
	return 1.0 - smoothstep(0.16 - blur, 0.16 + blur, abs(distance));
}

float box(vec2 p, vec2 size) {
	vec2 d = abs(p) - size;
	return max(d.x, d.y);
}

void fragment() {
	float blur = max(fwidth(at.x) + fwidth(at.y), 0.02) * 0.7;
	float stripe = smoothstep(-0.1, 0.1, sin(at.y * 3.14159 / 5.75));
	vec3 color = grass * mix(0.9, 1.1, stripe);
	// Tufts, up close only.
	vec2 cell = floor(at * 5.0);
	float tuft = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	color *= mix(1.0, 0.93 + 0.14 * tuft, clamp(1.0 - blur * 8.0, 0.0, 1.0));
	vec3 team = at.y > 0.0 ? first : second;
	float end = half_size.y - abs(at.y);
	float is_goal = step(end, 0.0);
	color = mix(color, team * 0.75, is_goal);
	color = mix(color, team, 0.13 * smoothstep(half_size.y, 0.0, end));
	float lines = line(at.y, blur);
	lines = max(lines, line(length(at) - 9.0, blur));
	lines = max(lines, 1.0 - smoothstep(0.55 - blur, 0.55 + blur, length(at)));
	lines = max(lines, line(box(vec2(at.x, end), vec2(15.0, 14.0)), blur) * step(0.0, end));
	lines = max(lines, line(box(vec2(at.x, end), vec2(10.5, 6.0)), blur) * step(0.0, end));
	lines = max(lines, line(end, blur) * step(abs(at.x), goal_half));
	color = mix(color, vec3(0.96), lines * 0.92);
	ALBEDO = color;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
