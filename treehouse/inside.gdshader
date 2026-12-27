shader_type spatial;
// The hollow: bare warm wood with rings in it.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;

void fragment() {
	float wander = texture(specks, UV * vec2(0.01, 0.012)).r;
	float rings = texture(specks, vec2(0.3, UV.y * 0.05 + wander * 0.35)).r;
	float fine = texture(specks, vec2(UV.x * 0.03, UV.y * 0.22)).r;
	vec3 color = mix(vec3(0.3, 0.14, 0.06), vec3(0.72, 0.42, 0.2), smoothstep(0.3, 0.7, rings * 0.7 + fine * 0.3));
	ALBEDO = color;
	EMISSION = color * vec3(0.17, 0.11, 0.06);
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
}
