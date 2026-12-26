shader_type sky;
// A fine afternoon with puffy clouds.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;

void sky() {
	float height = max(EYEDIR.y, 0.0);
	vec3 color = mix(vec3(0.62, 0.8, 0.92), vec3(0.13, 0.42, 0.82), pow(height, 0.55));
	if (EYEDIR.y > 0.02) {
		vec2 at = EYEDIR.xz / (EYEDIR.y + 0.18);
		float puff = texture(specks, at * 0.018).r * 0.6 + texture(specks, at * 0.05 + 0.3).r * 0.28 + texture(specks, at * 0.14).r * 0.12;
		float cloud = smoothstep(0.53, 0.6, puff) * smoothstep(0.02, 0.16, EYEDIR.y);
		float shade = smoothstep(0.55, 0.8, puff);
		color = mix(color, mix(vec3(1.0, 0.98, 0.94), vec3(0.78, 0.84, 0.92), shade), cloud);
	}
	if (LIGHT0_ENABLED) {
		float sun = dot(EYEDIR, LIGHT0_DIRECTION);
		color += vec3(1.0, 0.85, 0.55) * (smoothstep(0.9985, 0.999, sun) * 1.5 + pow(max(sun, 0.0), 60.0) * 0.25);
	}
	COLOR = color;
}
