shader_type spatial;
// What a course stands on, seen from very close: warm paving with moss in the
// joins, and lawns with mown stripes and daisies.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 at = world.xz;
	float blur = max(fwidth(at.x), fwidth(at.y));
	float near = 1.0 - smoothstep(0.2, 1.2, blur);
	float fine = texture(specks, at * 0.11).r;
	float broad = texture(specks, at * 0.0016 + 0.37).r * 0.86 + texture(specks, at * 0.012).r * 0.1 + fine * 0.04;
	// Paving in a running bond.
	vec2 size = vec2(18.0, 9.0);
	vec2 spot = at / size;
	spot.x += 0.5 * mod(floor(spot.y), 2.0);
	vec2 edge = (0.5 - abs(fract(spot) - 0.5)) * size;
	float join = 1.0 - smoothstep(0.22, 0.34 + blur, min(edge.x, edge.y));
	vec3 stone = mix(vec3(0.6, 0.42, 0.31), vec3(0.68, 0.53, 0.4), hash(floor(spot)));
	stone *= 0.82 + 0.3 * fine;
	stone = mix(stone, vec3(0.16, 0.24, 0.08), join * 0.85);
	// Lawn.
	float stripe = step(0.5, fract((at.x + at.y) / 34.0));
	vec3 lawn = mix(vec3(0.14, 0.3, 0.05), vec3(0.18, 0.36, 0.06), stripe) * (0.7 + 0.55 * fine);
	vec2 cell = floor(at / 3.1);
	vec2 flower = (cell + 0.25 + 0.5 * vec2(hash(cell), hash(cell + 7.0))) * 3.1;
	float daisy = step(0.8, hash(cell + 3.0)) * near;
	float away = length(at - flower);
	lawn = mix(lawn, vec3(0.92), daisy * (1.0 - smoothstep(0.24, 0.3, away)));
	lawn = mix(lawn, vec3(0.95, 0.7, 0.1), daisy * (1.0 - smoothstep(0.09, 0.13, away)));
	float is_lawn = smoothstep(0.49, 0.505, broad);
	float rim = is_lawn * (1.0 - smoothstep(0.505, 0.522, broad));
	ALBEDO = mix(mix(stone, lawn, is_lawn), vec3(0.32, 0.2, 0.1), rim * 0.8);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
