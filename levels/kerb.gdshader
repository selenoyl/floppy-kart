shader_type spatial;
// Red and white blocks along the edge of the road.

void fragment() {
	float block = step(0.5, fract(UV.y / 4.0));
	ALBEDO = mix(vec3(0.72, 0.1, 0.08), vec3(0.85), block);
	ROUGHNESS = 0.7;
}
