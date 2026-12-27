shader_type spatial;
// Packed dirt with darker patches, and rings around the middle.

uniform vec3 dirt : source_color = vec3(0.78, 0.52, 0.31);
uniform vec3 dark : source_color = vec3(0.66, 0.41, 0.24);
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float big = texture(noise, at / 90.0).r;
	float small = texture(noise, at / 13.0).r;
	vec3 color = mix(dirt, dark, smoothstep(0.35, 0.7, big * 0.65 + small * 0.35));
	color *= mix(0.93, 1.05, texture(noise, at / 3.1).r);
	ALBEDO = color;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
