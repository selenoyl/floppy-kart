shader_type sky;
// The last golden hour of the day, with mist over the forest.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
uniform vec3 haze : source_color = vec3(1.0, 0.76, 0.46);

void sky() {
	float height = max(EYEDIR.y, 0.0);
	vec3 color = mix(haze, vec3(0.98, 0.7, 0.5), smoothstep(0.02, 0.2, height));
	color = mix(color, vec3(0.6, 0.62, 0.68), smoothstep(0.14, 0.45, height));
	color = mix(color, vec3(0.24, 0.42, 0.62), smoothstep(0.35, 1.0, height));
	if (EYEDIR.y > 0.02) {
		vec2 at = EYEDIR.xz / (EYEDIR.y + 0.2);
		float puff = texture(specks, at * vec2(0.03, 0.014)).r * 0.6 + texture(specks, at * vec2(0.1, 0.05) + 0.3).r * 0.4;
		float cloud = smoothstep(0.5, 0.72, puff) * smoothstep(0.02, 0.16, EYEDIR.y);
		color = mix(color, vec3(1.0, 0.84, 0.66), cloud * 0.75);
	}
	if (LIGHT0_ENABLED) {
		float sun = dot(EYEDIR, LIGHT0_DIRECTION);
		color += vec3(1.0, 0.72, 0.34) * (smoothstep(0.9945, 0.996, sun) * 1.5 + pow(max(sun, 0.0), 40.0) * 0.5 + pow(max(sun, 0.0), 6.0) * 0.22);
	}
	COLOR = color;
}
