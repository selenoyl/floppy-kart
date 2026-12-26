shader_type spatial;
// Hair and whiskers in whatever color was picked. The mesh's own colors only
// say what is lighter and what is darker.

uniform vec3 color : source_color = vec3(1.0);

void fragment() {
	float light = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	ALBEDO = color * mix(0.7, 1.2, smoothstep(0.0, 0.8, light));
	ROUGHNESS = 0.55;
}
