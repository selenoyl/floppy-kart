shader_type spatial;
// Mini golf felt, seen from up close: fuzzy, with brushed stripes.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float fuzz = texture(specks, world.xz * 1.3).r;
	float worn = texture(specks, world.xz * 0.07).r;
	float brushed = step(0.5, fract((world.x + world.z) * 0.9));
	ALBEDO = COLOR.rgb * (0.74 + 0.4 * fuzz + 0.25 * worn + 0.08 * brushed);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
