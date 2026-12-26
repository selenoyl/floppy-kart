shader_type sky;
// Always nearly sundown.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;

void sky() {
	float height = max(EYEDIR.y, 0.0);
	vec3 color = mix(vec3(1.0, 0.66, 0.36), vec3(0.93, 0.5, 0.36), smoothstep(0.0, 0.16, height));
	color = mix(color, vec3(0.42, 0.42, 0.62), smoothstep(0.08, 0.42, height));
	color = mix(color, vec3(0.13, 0.22, 0.46), smoothstep(0.35, 1.0, height));
	if (EYEDIR.y > 0.01) {
		vec2 at = EYEDIR.xz / (EYEDIR.y + 0.12);
		// Long thin clouds, lit from below.
		float puff = texture(specks, at * vec2(0.008, 0.03)).r * 0.65 + texture(specks, at * vec2(0.03, 0.1) + 0.3).r * 0.35;
		float cloud = smoothstep(0.52, 0.68, puff) * smoothstep(0.01, 0.12, EYEDIR.y) * (1.0 - smoothstep(0.5, 0.9, EYEDIR.y));
		color = mix(color, mix(vec3(1.0, 0.6, 0.4), vec3(0.75, 0.42, 0.45), height * 2.0), cloud * 0.8);
	}
	if (LIGHT0_ENABLED) {
		float sun = dot(EYEDIR, LIGHT0_DIRECTION);
		color += vec3(1.0, 0.75, 0.4) * (smoothstep(0.9955, 0.9965, sun) * 1.4 + pow(max(sun, 0.0), 24.0) * 0.4);
	}
	COLOR = color;
}
