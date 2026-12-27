shader_type spatial;
// Mown grass beside a highway, and the odd bit nobody mows.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world.xz;
	float near = 1.0 - smoothstep(0.1, 0.7, max(fwidth(at.x), fwidth(at.y)));
	float broad = texture(specks, at * 0.0031).r * 0.7 + texture(specks, at * 0.017).r * 0.3;
	float fine = texture(specks, at * 0.15).r;
	float blades = texture(specks, at * vec2(0.9, 0.35)).r;
	vec3 grass = mix(vec3(0.055, 0.11, 0.05), vec3(0.13, 0.19, 0.075), broad) * (0.75 + 0.3 * fine + 0.3 * (blades - 0.5) * near);
	grass *= 1.0 + 0.09 * sign(sin(at.x * 0.55 + at.y * 0.2)) * near;
	ALBEDO = mix(grass, vec3(0.2, 0.17, 0.11), smoothstep(0.58, 0.66, broad + (fine - 0.5) * 0.12) * 0.7);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
