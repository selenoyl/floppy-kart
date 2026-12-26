shader_type spatial;
// A blue test crate with bright edges and a slow shimmer.

void fragment() {
	vec2 face = fract(UV * vec2(3.0, 2.0));
	float edge = step(0.4, max(abs(face.x - 0.5), abs(face.y - 0.5)));
	float shimmer = pow(0.5 + 0.5 * sin((face.x + face.y) * 5.0 - TIME * 3.0), 10.0);
	ALBEDO = mix(vec3(0.05, 0.3, 0.55), vec3(0.95, 0.72, 0.1), edge);
	EMISSION = vec3(0.1, 0.35, 0.5) * (0.35 + shimmer);
	ROUGHNESS = 0.4;
}
