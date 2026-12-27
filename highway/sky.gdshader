shader_type sky;
// The sun has just about gone, and the city has its lights on.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;

void sky() {
	float height = max(EYEDIR.y, 0.0);
	float west = 0.0;
	if (LIGHT0_ENABLED) {
		west = pow(max(dot(normalize(EYEDIR.xz), normalize(LIGHT0_DIRECTION.xz)) * 0.5 + 0.5, 0.0), 1.6);
	}
	vec3 low = mix(vec3(0.46, 0.3, 0.5), vec3(1.0, 0.44, 0.2), west);
	vec3 middle = mix(vec3(0.22, 0.2, 0.46), vec3(0.72, 0.32, 0.46), west);
	vec3 color = mix(low, middle, smoothstep(0.0, 0.17, height));
	color = mix(color, vec3(0.13, 0.15, 0.4), smoothstep(0.1, 0.45, height));
	color = mix(color, vec3(0.04, 0.06, 0.2), smoothstep(0.35, 1.0, height));
	if (EYEDIR.y > 0.01) {
		vec2 at = EYEDIR.xz / (EYEDIR.y + 0.14);
		float puff = texture(specks, at * vec2(0.022, 0.008)).r * 0.65 + texture(specks, at * vec2(0.08, 0.03) + 0.3).r * 0.35;
		float cloud = smoothstep(0.5, 0.66, puff) * smoothstep(0.01, 0.1, EYEDIR.y) * (1.0 - smoothstep(0.45, 0.85, EYEDIR.y));
		vec3 lit = mix(vec3(0.42, 0.28, 0.5), vec3(1.0, 0.45, 0.32), west);
		color = mix(color, mix(lit, vec3(0.16, 0.14, 0.32), smoothstep(0.1, 0.5, height)), cloud * 0.75);
		vec2 cell = floor(at * 34.0);
		float luck = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
		float star = step(0.985, luck) * smoothstep(0.32, 0.05, length(fract(at * 34.0) - 0.5));
		color += vec3(0.9, 0.92, 1.0) * star * smoothstep(0.22, 0.6, height) * (1.0 - cloud);
	}
	COLOR = color;
}
