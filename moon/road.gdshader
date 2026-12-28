shader_type spatial;
// Slabs at the base, packed dust everywhere else, and cheese in the mine. UV.y
// is how far along the road it is, in meters. Also paints the kerbs.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 mine;
uniform float slabs_to = 130.0;
uniform float slabs_from = 1430.0;
uniform float width = 15.0;
// Stripes for the kerbs instead.
uniform bool is_kerb = false;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float along = UV.y;
	float side = (UV.x - 0.5) * width;
	float small = texture(noise, at.xz * 0.03).r;
	float fine = texture(noise, at.xz * 0.5).r;
	vec3 color;
	if (is_kerb) {
		color = mix(vec3(0.95, 0.95, 0.93), vec3(0.98, 0.5, 0.12), step(0.5, fract(along / 4.0)));
		color *= 0.9 + 0.14 * fine;
	} else {
		// Packed by many wheels, with the marks of their treads.
		color = mix(vec3(0.42, 0.43, 0.48), vec3(0.53, 0.53, 0.56), small) * (0.86 + 0.24 * fine);
		float track = smoothstep(1.0, 0.7, abs(abs(side) - 3.2));
		float tread = step(0.5, fract(along * 1.6 + abs(fract(side * 0.8) - 0.5)));
		color *= 1.0 - track * (0.1 + 0.1 * tread);
		float on_slabs = max(1.0 - smoothstep(slabs_to - 1.5, slabs_to + 1.5, along + (small - 0.5) * 9.0), smoothstep(slabs_from - 1.5, slabs_from + 1.5, along + (small - 0.5) * 9.0));
		vec3 slab = mix(vec3(0.6, 0.63, 0.69), vec3(0.7, 0.72, 0.76), small) * (0.93 + 0.1 * fine);
		float seam = min(abs(fract(along / 5.0) - 0.5) * 5.0, abs(abs(side) - 3.75));
		slab *= 1.0 - 0.35 * smoothstep(0.08, 0.02, seam);
		color = mix(color, slab, on_slabs);
		float dash = smoothstep(0.17, 0.12, abs(side)) * step(0.5, fract(along / 8.0));
		color = mix(color, vec3(1.0, 0.62, 0.12), dash * 0.9);
		vec3 cheese = mix(vec3(0.93, 0.66, 0.16), vec3(1.0, 0.78, 0.3), small) * (0.92 + 0.12 * fine);
		cheese *= 1.0 - 0.12 * track;
		float is_in = step(mine.x, along) * step(along, mine.y);
		color = mix(color, cheese, is_in);
		EMISSION = pow(cheese, vec3(2.2)) * 0.4 * is_in;
	}
	ALBEDO = pow(color, vec3(2.2));
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
