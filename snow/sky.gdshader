shader_type sky;
// A clear, cold morning with a low sun and a few long clouds.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;

void sky() {
	float height = max(EYEDIR.y, 0.0);
	vec3 color = mix(vec3(0.97, 0.8, 0.7), vec3(0.6, 0.77, 0.92), smoothstep(0.0, 0.2, height));
	color = mix(color, vec3(0.22, 0.46, 0.78), pow(smoothstep(0.08, 1.0, height), 0.75));
	if (EYEDIR.y > 0.02) {
		vec2 at = EYEDIR.xz / (EYEDIR.y + 0.14);
		at = vec2(at.x * 0.35, at.y);
		float puff = texture(specks, at * 0.022).r * 0.6 + texture(specks, at * 0.06 + 0.3).r * 0.28 + texture(specks, at * 0.16).r * 0.12;
		float cloud = smoothstep(0.52, 0.68, puff) * smoothstep(0.02, 0.14, EYEDIR.y);
		color = mix(color, mix(vec3(1.0, 0.9, 0.84), vec3(0.95, 0.97, 1.0), smoothstep(0.05, 0.35, height)), cloud * 0.8);
	}
	if (LIGHT0_ENABLED) {
		float sun = dot(EYEDIR, LIGHT0_DIRECTION);
		color += vec3(1.0, 0.8, 0.5) * (smoothstep(0.9982, 0.9988, sun) * 1.5 + pow(max(sun, 0.0), 40.0) * 0.3);
	}
	COLOR = color;
}
