shader_type spatial;
// Trampled dirt with oil stains, bits of rust and the tracks of forklifts.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world.xz;
	float near = 1.0 - smoothstep(0.1, 0.7, max(fwidth(at.x), fwidth(at.y)));
	float broad = texture(specks, at * 0.007).r * 0.65 + texture(specks, at * 0.031).r * 0.35;
	float fine = texture(specks, at * 0.17).r;
	float grit = texture(specks, at * 0.9).r;
	vec3 color = mix(vec3(0.25, 0.185, 0.135), vec3(0.39, 0.3, 0.215), broad) * (0.8 + 0.3 * fine + 0.3 * (grit - 0.5) * near);
	// Rust that washed out of the heaps.
	color = mix(color, vec3(0.36, 0.2, 0.11), smoothstep(0.5, 0.85, texture(specks, at * 0.011 + 0.4).r) * 0.35);
	// Puddles of old oil.
	// One here and there, round but not quite.
	vec2 cell = floor(at / 11.0);
	vec2 luck = fract(sin(vec2(dot(cell, vec2(12.99, 78.23)), dot(cell, vec2(39.35, 11.13)))) * 4375.85);
	vec2 gap = (fract(at / 11.0) - 0.25 - 0.5 * luck) * 11.0;
	float wobble = 0.16 * sin(atan(gap.y, gap.x) * 3.0 + luck.x * 20.0) + 0.1 * sin(atan(gap.y, gap.x) * 5.0 + luck.y * 30.0);
	float reach = 1.5 * (luck.x + luck.y - 0.75);
	float spill = reach > 0.25 ? 1.0 - smoothstep(0.94, 1.0, length(gap) / reach - wobble) : 0.0;
	color = mix(color, vec3(0.035, 0.03, 0.035), spill * 0.85);
	// Two pairs of ruts down every lane.
	vec2 along = abs(at.x) < abs(at.y) ? at : at.yx;
	float ruts = 0.0;
	for (int i = 0; i < 2; i++) {
		float middle = (i == 0 ? -2.6 : 2.9) + sin(along.y * 0.11 + float(i) * 2.0) * 0.5;
		ruts = max(ruts, 1.0 - smoothstep(0.16, 0.38, abs(abs(along.x - middle) - 0.85)));
	}
	ruts *= step(17.0, abs(along.y)) * (1.0 - spill);
	color *= 1.0 - ruts * (0.22 + 0.14 * step(0.5, fract(along.y * 2.4)) * near);
	ALBEDO = color;
	ROUGHNESS = mix(1.0, 0.18, spill);
	SPECULAR = mix(0.1, 0.6, spill);
}
