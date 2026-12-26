shader_type spatial;
render_mode unshaded;
// Arrows racing along a glowing blue plate, with a shimmer running over them.

void fragment() {
	vec2 at = vec2(UV2.x - 0.5, UV2.y);
	float arrows = fract((at.y + abs(at.x) * 0.7) * 3.0 + TIME * 1.6);
	float arrow = smoothstep(0.0, 0.08, arrows) * (1.0 - smoothstep(0.32, 0.4, arrows));
	float shimmer = pow(0.5 + 0.5 * sin((at.x * 5.0 - at.y * 9.0) + TIME * 7.0), 8.0);
	float edge = smoothstep(0.40, 0.5, max(abs(at.x), abs(at.y - 0.5)));
	vec3 color = mix(vec3(0.02, 0.22, 0.75), vec3(0.05, 0.6, 1.4), at.y);
	color = mix(color, vec3(1.3, 1.6, 1.8), arrow * 0.85);
	color += vec3(0.4, 0.9, 1.2) * shimmer * 0.55 + vec3(0.2, 0.9, 1.6) * edge * (0.7 + 0.3 * sin(TIME * 5.0));
	ALBEDO = color;
}
