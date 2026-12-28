shader_type sky;
// A bright afternoon with fat white clouds over the sea.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;

void sky() {
	float height = max(EYEDIR.y, 0.0);
	vec3 color = mix(vec3(0.72, 0.9, 0.95), vec3(0.3, 0.68, 0.93), smoothstep(0.0, 0.25, height));
	color = mix(color, vec3(0.08, 0.36, 0.78), smoothstep(0.2, 0.95, height));
	if (EYEDIR.y > 0.01) {
		vec2 at = EYEDIR.xz / (EYEDIR.y + 0.22);
		float puff = texture(specks, at * 0.011).r * 0.66 + texture(specks, at * 0.031 + 0.3).r * 0.25 + texture(specks, at * 0.08 + 0.6).r * 0.09;
		float cloud = smoothstep(0.53, 0.6, puff) * smoothstep(0.02, 0.12, EYEDIR.y);
		color = mix(color, mix(vec3(0.8, 0.88, 0.96), vec3(1.0), smoothstep(0.55, 0.66, puff)), cloud * 0.92);
	}
	if (LIGHT0_ENABLED) {
		float sun = dot(EYEDIR, LIGHT0_DIRECTION);
		color += vec3(1.0, 0.92, 0.7) * (smoothstep(0.9985, 0.999, sun) * 1.2 + pow(max(sun, 0.0), 60.0) * 0.3);
	}
	COLOR = color;
}
