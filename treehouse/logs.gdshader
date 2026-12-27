shader_type spatial;
// A rail of two logs, on top of each other. UV is around and metres along.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying float height;
varying vec3 facing;

void vertex() {
	facing = NORMAL;
	height = UV.x;
}

void fragment() {
	float inside = fract(height * 2.0);
	float is_side = 1.0 - smoothstep(0.5, 0.8, abs(facing.y));
	float round_ = 1.0 - pow(abs(inside * 2.0 - 1.0), 3.0) * 0.75 * is_side;
	float grain = texture(specks, vec2(height * 0.3 + floor(height * 2.0) * 0.4, UV.y * 0.02)).r;
	float fine = texture(specks, vec2(height * 0.9, UV.y * 0.09)).r;
	ALBEDO = mix(vec3(0.36, 0.2, 0.1), vec3(0.72, 0.48, 0.27), grain) * (0.75 + 0.4 * fine) * round_;
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
}
