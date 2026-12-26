shader_type spatial;
// Speckled grey road with worn tyre tracks, edge lines, a dashed middle and a
// checkered start line.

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
	return mix(mix(hash(cell), hash(cell + vec2(1, 0)), f.x),
			mix(hash(cell + vec2(0, 1)), hash(cell + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float near = 1.0 - smoothstep(0.03, 0.12, fwidth(world.x) + fwidth(world.z));
	float speckle = (hash(floor(world.xz * 14.0)) - 0.5) * near;
	float patches = noise(world.xz * 0.25);
	vec3 color = vec3(0.2, 0.21, 0.235) * (0.88 + 0.24 * patches + 0.22 * speckle);
	float across = abs(UV.x - 0.5) * 2.0;
	// Darker where most karts drive.
	color *= 1.0 - 0.16 * smoothstep(0.17, 0.0, abs(across - 0.38)) * (0.5 + 0.5 * noise(vec2(UV.x * 9.0, UV.y * 0.2)));
	float wear = 0.75 + 0.25 * noise(world.xz * 2.0);
	color = mix(color, vec3(0.92, 0.7, 0.1), wear * step(0.93, across) * step(across, 0.955));
	color = mix(color, vec3(0.8), wear * step(across, 0.018) * step(0.5, fract(UV.y / 8.0)));
	if (UV.y < 2.0) {
		vec2 square = floor(vec2(UV.x * 15.0, UV.y));
		color = mix(vec3(0.05), vec3(0.9), mod(square.x + square.y, 2.0));
	}
	ALBEDO = color * mix(vec3(0.72, 0.78, 0.9), vec3(1.4, 1.33, 1.18), lamp_pools(world.xz));
	ROUGHNESS = 0.75 - 0.2 * patches;
}
