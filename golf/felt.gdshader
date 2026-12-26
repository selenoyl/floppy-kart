shader_type spatial;
// Mini golf felt: bright green, brushed in stripes, with a painted edge, a
// dotted middle and a checkered start line.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float across = abs(UV.x - 0.5) * 2.0;
	float fuzz = texture(specks, world.xz * 0.21).r;
	float patches = texture(specks, world.xz * 0.004).r;
	float brushed = step(0.5, fract(UV.y / 24.0));
	vec3 color = mix(vec3(0.035, 0.255, 0.1), vec3(0.047, 0.315, 0.118), brushed);
	color *= 0.72 + 0.42 * fuzz + 0.2 * patches;
	// Flattened where most karts drive.
	color *= 1.0 - 0.12 * smoothstep(0.17, 0.0, abs(across - 0.38));
	color = mix(color, vec3(0.86, 0.88, 0.8), step(0.935, across) * step(across, 0.96));
	// Dots down the middle, like the stripe round a practice ball.
	vec2 dot_at = vec2((UV.x - 0.5) * 15.0, (fract(UV.y / 6.0) - 0.5) * 6.0);
	color = mix(color, vec3(0.86, 0.88, 0.8), 1.0 - smoothstep(0.2, 0.26, length(dot_at)));
	if (UV.y < 2.0) {
		vec2 square = floor(vec2(UV.x * 15.0, UV.y));
		color = mix(vec3(0.05), vec3(0.9), mod(square.x + square.y, 2.0));
	}
	ALBEDO = color;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
