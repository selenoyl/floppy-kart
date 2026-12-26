shader_type spatial;
// A muddy green river, a long way down. It dips and rings where someone falls in.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
instance uniform float dip = 0.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(length(VERTEX.xz) * 0.7) * dip * 0.6;
}

void fragment() {
	vec2 at = world.xz;
	float a = texture(specks, at * vec2(0.03, 0.012) + vec2(0.0, TIME * 0.03)).r;
	float b = texture(specks, at * vec2(0.05, 0.02) + vec2(0.3, TIME * 0.045)).r;
	float foam = smoothstep(0.6, 0.72, a * 0.5 + b * 0.5);
	vec3 color = mix(vec3(0.05, 0.24, 0.22), vec3(0.12, 0.42, 0.36), a);
	color = mix(color, vec3(0.78, 0.86, 0.74), foam * 0.6);
	ALBEDO = color;
	EMISSION = color * 0.08;
	ROUGHNESS = 0.3;
}
