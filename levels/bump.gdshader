shader_type spatial;
// Yellow and black blocks along a speed bump.

varying float along;

void vertex() {
	along = VERTEX.y;
}

void fragment() {
	ALBEDO = mix(vec3(0.07), vec3(0.95, 0.72, 0.05), step(0.5, fract(along / 1.5)));
	ROUGHNESS = 0.6;
}
