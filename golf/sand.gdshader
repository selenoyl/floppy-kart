shader_type spatial;
// Raked sand. The color fades to a wet edge.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float fine = texture(specks, world.xz * 0.3).r;
	float lines = 0.5 + 0.5 * sin(length(UV) * 26.0 + fine * 1.5);
	float rim = smoothstep(0.86, 0.97, length(UV));
	vec3 color = vec3(0.86, 0.68, 0.4) * (0.78 + 0.2 * fine + 0.1 * lines);
	ALBEDO = mix(color, vec3(0.55, 0.4, 0.2), rim * 0.7);
	ROUGHNESS = 1.0;
}
