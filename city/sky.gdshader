shader_type sky;
// A pale morning with smoke all over it.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;

void sky() {
	float height = max(EYEDIR.y, 0.0);
	vec3 color = mix(vec3(0.66, 0.66, 0.64), vec3(0.5, 0.57, 0.64), smoothstep(0.0, 0.25, height));
	color = mix(color, vec3(0.3, 0.4, 0.52), smoothstep(0.2, 1.0, height));
	if (EYEDIR.y > 0.01) {
		vec2 at = EYEDIR.xz / (EYEDIR.y + 0.22) + TIME * 0.0015;
		float puff = texture(specks, at * 0.008).r * 0.5 + texture(specks, at * 0.021 + 0.3).r * 0.3 + texture(specks, at * 0.06 + 0.7).r * 0.2;
		float cloud = smoothstep(0.44, 0.66, puff) * smoothstep(0.01, 0.16, EYEDIR.y);
		float below = texture(specks, at * 0.013 + 0.13).r;
		color = mix(color, mix(vec3(0.4, 0.41, 0.43), vec3(0.72, 0.7, 0.66), below), cloud * 0.75);
	}
	if (LIGHT0_ENABLED) {
		// The sun, as far as it gets through.
		float sun = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		color += vec3(1.0, 0.82, 0.55) * (pow(sun, 220.0) * 0.6 + pow(sun, 14.0) * 0.22);
	}
	COLOR = color;
}
