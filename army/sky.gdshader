shader_type sky;
// Grey clouds with blue in between. It might rain, or it might be told not to.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;

void sky() {
	float height = max(EYEDIR.y, 0.0);
	vec3 color = mix(vec3(0.78, 0.82, 0.82), vec3(0.3, 0.48, 0.68), pow(height, 0.6));
	if (EYEDIR.y > 0.01) {
		vec2 at = EYEDIR.xz / (EYEDIR.y + 0.16);
		float puff = texture(specks, at * 0.014).r * 0.62 + texture(specks, at * 0.045 + 0.3).r * 0.26 + texture(specks, at * 0.13).r * 0.12;
		float cloud = smoothstep(0.42, 0.56, puff) * smoothstep(0.0, 0.14, EYEDIR.y);
		float shade = smoothstep(0.45, 0.78, puff);
		color = mix(color, mix(vec3(0.94, 0.94, 0.9), vec3(0.56, 0.61, 0.65), shade), cloud * 0.92);
	}
	if (LIGHT0_ENABLED) {
		float sun = dot(EYEDIR, LIGHT0_DIRECTION);
		color += vec3(1.0, 0.9, 0.7) * (pow(max(sun, 0.0), 40.0) * 0.35);
	}
	COLOR = color;
}
