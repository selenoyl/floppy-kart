shader_type spatial;
// Sand with ripples, dry cracked patches and scattered pebbles.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 hash(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

void fragment() {
	vec2 at = world.xz;
	float blur = max(fwidth(at.x), fwidth(at.y));
	float near = 1.0 - smoothstep(0.15, 0.9, blur);
	float broad = texture(specks, at * 0.0021).r * 0.75 + texture(specks, at * 0.013).r * 0.25;
	float fine = texture(specks, at * 0.13).r;
	float ripple = 0.5 + 0.5 * sin(at.x * 1.1 + at.y * 0.5 + texture(specks, at * 0.01).r * 14.0);
	vec3 sand = mix(vec3(0.72, 0.45, 0.26), vec3(0.82, 0.58, 0.37), broad) * (0.84 + 0.2 * fine + 0.07 * ripple * near);
	// Cracks run between cells of dried mud.
	vec2 cell = floor(at / 3.4);
	vec2 spot = fract(at / 3.4);
	float first = 9.0;
	float second = 9.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 next = vec2(float(x), float(y));
			float away = length(next + hash(cell + next) - spot);
			if (away < first) {
				second = first;
				first = away;
			} else if (away < second) {
				second = away;
			}
		}
	}
	float dry = smoothstep(0.56, 0.62, broad);
	float crack = (1.0 - smoothstep(0.02, 0.07 + blur * 0.4, second - first)) * near;
	vec3 mud = vec3(0.68, 0.43, 0.27) * (0.85 + 0.25 * fine) * (1.0 - 0.55 * crack);
	vec3 color = mix(sand, mud, dry);
	float pebble = step(0.86, hash(floor(at / 1.3) + 5.0).x) * near;
	float round_ = length(fract(at / 1.3) - 0.5) * 1.3;
	color = mix(color, vec3(0.5, 0.33, 0.24), pebble * (1.0 - smoothstep(0.13, 0.18, round_)));
	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
