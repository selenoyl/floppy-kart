shader_type spatial;
// Grey road with yellow edge lines, a dashed middle and a checkered start line.

void fragment() {
	vec3 color = vec3(0.3, 0.31, 0.34);
	float across = abs(UV.x - 0.5) * 2.0;
	// Joins between floor panels.
	color *= 1.0 - 0.12 * step(0.985, fract(UV.y / 6.0));
	color = mix(color, vec3(0.95, 0.75, 0.1), step(0.93, across) * step(across, 0.97));
	color = mix(color, vec3(0.8), step(across, 0.02) * step(0.5, fract(UV.y / 8.0)));
	if (UV.y < 2.4) {
		vec2 square = floor(vec2(UV.x * 13.0, UV.y / 0.8));
		color = mix(vec3(0.05), vec3(0.95), mod(square.x + square.y, 2.0));
	}
	ALBEDO = color;
	ROUGHNESS = 0.8;
}
