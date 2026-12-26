shader_type spatial;
// Painted concrete that has seen a lot of crash tests: big slabs, worn paint,
// oil stains, tyre marks and faded lane lines.

uniform vec3 concrete : source_color = vec3(0.33, 0.33, 0.31);
uniform vec3 paint : source_color = vec3(0.22, 0.29, 0.28);
uniform vec3 lines : source_color = vec3(0.85, 0.66, 0.16);
uniform sampler2D specks : filter_linear, repeat_enable;
varying vec3 world;

#include "res://levels/lamp_pools.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	// The texture blends the four corners by itself.
	return textureLod(specks, (cell + f + 0.5) / 256.0, 0.0).r;
}

// A pair of curved tyre marks somewhere in each big square.
float tyre_marks(vec2 at) {
	vec2 cell = floor(at / 34.0);
	vec2 middle = (cell + 0.2 + 0.6 * vec2(hash(cell), hash(cell + 9.0))) * 34.0;
	vec2 way = at - middle;
	float radius = 4.0 + 7.0 * hash(cell + 3.0);
	float ring = abs(abs(length(way) - radius) - 0.62);
	float turn = atan(way.y, way.x) + 6.283 * hash(cell + 5.0);
	float some = smoothstep(0.1, 0.5, sin(turn));
	return (1.0 - smoothstep(0.09, 0.17, ring)) * some * step(0.35, hash(cell + 1.0));
}

void fragment() {
	vec2 at = world.xz;
	float blur = max(fwidth(at.x), fwidth(at.y));
	float near = 1.0 - smoothstep(0.15, 0.9, blur);
	float wear = noise(at * 0.13) * 0.55 + noise(at * 0.6) * 0.3 + noise(at * 3.1) * 0.15;
	float bare = smoothstep(0.5, 0.78, wear);
	vec3 color = mix(paint, concrete, bare);
	color *= 0.9 + 0.2 * mix(0.5, noise(at * 14.0), near);
	// Joints between the slabs.
	vec2 slab = abs(fract(at / 20.0) - 0.5) * 20.0;
	float joint = smoothstep(9.93 - blur, 9.97, max(slab.x, slab.y));
	color *= 1.0 - 0.45 * joint * near;
	// Lane lines, worn away where the paint is.
	vec2 lane = abs(fract(at / 60.0 + 0.25) - 0.5) * 60.0;
	float dash = step(0.35, fract((lane.x < lane.y ? at.y : at.x) / 6.0));
	float line = (1.0 - smoothstep(0.14, 0.14 + blur, min(lane.x, lane.y))) * dash;
	color = mix(color, lines, line * (1.0 - 0.8 * bare));
	float stain = smoothstep(0.7, 0.86, noise(at * 0.21 + 40.0));
	color *= 1.0 - 0.4 * stain;
	color = mix(color, vec3(0.05), tyre_marks(at) * 0.75);
	ALBEDO = color * mix(vec3(0.62, 0.7, 0.82), vec3(1.45, 1.36, 1.16), lamp_pools(at));
	ROUGHNESS = mix(0.55, 0.95, bare) - 0.3 * stain;
}
