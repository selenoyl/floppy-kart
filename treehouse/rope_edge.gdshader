shader_type spatial;
// The rope along the edge of the road, so that everyone can see where it ends.

void fragment() {
	float twist = fract(UV.y * 1.4 + UV.x * 0.5);
	vec3 color = mix(vec3(0.92, 0.78, 0.5), vec3(0.62, 0.45, 0.24), smoothstep(0.55, 0.95, twist));
	ALBEDO = color * (1.0 - 0.6 * smoothstep(0.97, 1.0, twist));
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
