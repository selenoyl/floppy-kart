shader_type spatial;
// Red and white blocks along the edge of the road.

uniform vec3 dark = vec3(0.72, 0.1, 0.08);
uniform vec3 light = vec3(0.85);

void fragment() {
	float block = step(0.5, fract(UV.y / 4.0));
	ALBEDO = mix(dark, light, block);
	ROUGHNESS = 0.7;
}
