shader_type sky;
// A clear late afternoon, with a low sun.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
uniform vec3 haze : source_color = vec3(0.78, 0.87, 0.86);

void sky() {
	float height = max(EYEDIR.y, 0.0);
	vec3 color = mix(haze, vec3(0.66, 0.82, 0.92), smoothstep(0.02, 0.2, height));
	color = mix(color, vec3(0.4, 0.64, 0.86), smoothstep(0.14, 0.45, height));
	color = mix(color, vec3(0.16, 0.38, 0.68), smoothstep(0.35, 1.0, height));
	if (EYEDIR.y > 0.02) {
		vec2 at = EYEDIR.xz / (EYEDIR.y + 0.2);
		float puff = texture(specks, at * vec2(0.03, 0.014)).r * 0.6 + texture(specks, at * vec2(0.1, 0.05) + 0.3).r * 0.4;
		float cloud = smoothstep(0.5, 0.72, puff) * smoothstep(0.02, 0.16, EYEDIR.y);
		color = mix(color, vec3(1.0, 0.95, 0.86), cloud * 0.8);
	}
	if (LIGHT0_ENABLED) {
		float sun = dot(EYEDIR, LIGHT0_DIRECTION);
		color += vec3(1.0, 0.72, 0.34) * (smoothstep(0.9945, 0.996, sun) * 1.5 + pow(max(sun, 0.0), 40.0) * 0.45 + pow(max(sun, 0.0), 6.0) * 0.16);
	}
	COLOR = color;
}
