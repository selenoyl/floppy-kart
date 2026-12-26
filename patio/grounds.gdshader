shader_type spatial;
// The lawn with mown stripes and clover, and the flagstones by the clubhouse.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
uniform float terrace_ends = 18.6;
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
	float fine = texture(specks, at * 0.9).r;
	float broad = texture(specks, at * 0.035).r;
	if (at.y < terrace_ends) {
		float blur = fwidth(at.x) + fwidth(at.y);
		vec2 size = vec2(1.5, 1.05);
		vec2 spot = at / size;
		spot.x += 0.5 * mod(floor(spot.y), 2.0) + 0.17 * hash(vec2(floor(spot.y), 3.0));
		vec2 edge = (0.5 - abs(fract(spot) - 0.5)) * size;
		float join = 1.0 - smoothstep(0.02, 0.045 + blur, min(edge.x, edge.y));
		vec3 stone = mix(vec3(0.4, 0.35, 0.31), vec3(0.52, 0.46, 0.4), hash(floor(spot)));
		stone *= 0.75 + 0.4 * fine;
		ALBEDO = mix(stone, mix(vec3(0.16, 0.13, 0.1), vec3(0.12, 0.2, 0.06), step(0.5, broad)), join * 0.85);
	} else {
		float stripe = step(0.5, fract(at.x / 4.4));
		vec3 lawn = mix(vec3(0.13, 0.27, 0.06), vec3(0.19, 0.36, 0.08), stripe);
		// Nobody has watered it for a while.
		lawn = mix(lawn, vec3(0.27, 0.32, 0.09), smoothstep(0.56, 0.74, broad) * 0.4);
		ALBEDO = lawn * (0.65 + 0.6 * fine);
	}
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
