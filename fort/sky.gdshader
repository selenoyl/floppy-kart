shader_type sky;
// The sun is going down behind the smog.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;

void sky() {
	float height = max(EYEDIR.y, 0.0);
	vec3 color = mix(vec3(1.0, 0.52, 0.24), vec3(0.86, 0.34, 0.27), smoothstep(0.0, 0.16, height));
	color = mix(color, vec3(0.4, 0.25, 0.42), smoothstep(0.08, 0.42, height));
	color = mix(color, vec3(0.1, 0.11, 0.27), smoothstep(0.35, 1.0, height));
	if (EYEDIR.y > 0.01) {
		vec2 at = EYEDIR.xz / (EYEDIR.y + 0.12);
		// Long thin clouds, lit from below.
		float puff = texture(specks, at * vec2(0.008, 0.03)).r * 0.65 + texture(specks, at * vec2(0.03, 0.1) + 0.3).r * 0.35;
		float cloud = smoothstep(0.52, 0.68, puff) * smoothstep(0.01, 0.12, EYEDIR.y) * (1.0 - smoothstep(0.5, 0.9, EYEDIR.y));
		color = mix(color, mix(vec3(1.0, 0.5, 0.32), vec3(0.55, 0.28, 0.38), height * 2.0), cloud * 0.8);
	}
	if (LIGHT0_ENABLED) {
		float sun = dot(EYEDIR, LIGHT0_DIRECTION);
		color += vec3(1.0, 0.75, 0.4) * (smoothstep(0.9955, 0.9965, sun) * 1.4 + pow(max(sun, 0.0), 24.0) * 0.4);
	}
	COLOR = color;
}
