shader_type spatial;
// Mini golf water: bluer than water has any business being. It dips and rings
// where someone goes in.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
instance uniform float dip = 0.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(length(VERTEX.xz) * 0.9) * dip * 0.5;
}

void fragment() {
	vec2 at = world.xz;
	float a = texture(specks, at * 0.016 + TIME * 0.006).r;
	float b = texture(specks, at * 0.022 - TIME * 0.007).r;
	float lines = smoothstep(0.05, 0.0, abs(a - b));
	float shore = smoothstep(0.86, 1.0, length(UV * 2.0 - 1.0));
	vec3 color = mix(vec3(0.02, 0.3, 0.62), vec3(0.06, 0.5, 0.78), a);
	color = mix(color, vec3(0.55, 0.88, 0.95), max(lines * 0.55, shore * 0.5));
	ALBEDO = color;
	EMISSION = color * 0.12;
	ROUGHNESS = 0.35;
}
