shader_type spatial;
// Red desert rock in layers, with sand lying on top.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
uniform vec3 dark : source_color = vec3(0.45, 0.17, 0.09);
uniform vec3 light : source_color = vec3(0.82, 0.45, 0.24);
uniform vec3 on_top : source_color = vec3(0.905, 0.735, 0.566);
varying vec3 world;
varying vec3 world_normal;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 facing = abs(world_normal);
	vec2 at = facing.x > facing.z ? world.zy : world.xy;
	float wave = sin(at.x * 0.043) * 1.3 + sin(at.x * 0.11 + 1.0) * 0.5;
	float layers = texture(specks, vec2(0.37, (world.y + wave) * 0.021)).r;
	float thin = texture(specks, vec2(at.x * 0.0004, (world.y + wave) * 0.11)).r;
	float fine = texture(specks, at * vec2(0.05, 0.09)).r;
	vec3 rock = mix(dark, light, smoothstep(0.3, 0.7, layers * 0.6 + thin * 0.4));
	rock *= 0.72 + 0.5 * fine;
	vec3 sand = on_top * (0.8 + 0.3 * texture(specks, world.xz * 0.06).r);
	ALBEDO = mix(rock, sand, smoothstep(0.75, 0.9, world_normal.y));
	ROUGHNESS = 1.0;
	SPECULAR = 0.15;
}
