shader_type spatial;
render_mode specular_disabled;
// Treetops a long way down.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying vec3 world;
varying float own;
varying float height;

void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	own = fract(sin(dot(floor(middle.xz), vec2(12.9898, 78.233))) * 43758.5453);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	height = VERTEX.y;
}

void fragment() {
	float blobs = texture(specks, world.xz * 0.03 + world.y * 0.02).r;
	float fine = texture(specks, world.xz * 0.11).r;
	vec3 color = mix(vec3(0.05, 0.19, 0.08), vec3(0.17, 0.36, 0.09), own);
	color = mix(color, vec3(0.42, 0.42, 0.1), step(0.93, own));
	color *= (0.35 + 0.65 * smoothstep(-0.5, 0.9, height)) * (0.55 + 0.6 * blobs + 0.4 * fine);
	ALBEDO = color;
	ROUGHNESS = 1.0;
}
