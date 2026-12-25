shader_type spatial;
// One-metre grid with bolder lines every ten, so speed is easy to read.

uniform vec3 base_color : source_color = vec3(0.42, 0.44, 0.47);
uniform vec3 line_color : source_color = vec3(0.75, 0.77, 0.8);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float grid(vec2 p, float size, float width) {
	vec2 cell = abs(fract(p / size - 0.5) - 0.5) * size;
	vec2 aa = fwidth(p);
	vec2 line = 1.0 - smoothstep(vec2(width), vec2(width) + aa, cell);
	return max(line.x, line.y) * (1.0 - smoothstep(size * 0.2, size * 0.6, max(aa.x, aa.y)));
}

void fragment() {
	float small = grid(world.xz, 1.0, 0.015) * 0.45;
	float large = grid(world.xz, 10.0, 0.06);
	ALBEDO = mix(base_color, line_color, max(small, large));
	ROUGHNESS = 0.9;
}
