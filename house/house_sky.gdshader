shader_type sky;
// The garden, as far as anyone this small can see it.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;

void sky() {
	float height = EYEDIR.y;
	float turn = atan(EYEDIR.x, EYEDIR.z) / TAU;
	vec3 color = mix(vec3(1.0, 0.86, 0.66), vec3(0.45, 0.66, 0.9), smoothstep(0.0, 0.5, height));
	vec2 at = EYEDIR.xz / (abs(height) + 0.15);
	float cloud = smoothstep(0.5, 0.7, texture(specks, at * 0.03).r * 0.7 + texture(specks, at * 0.09).r * 0.3);
	color = mix(color, vec3(1.0, 0.93, 0.84), cloud * smoothstep(0.02, 0.2, height) * 0.8);
	// Trees, a hedge and the lawn, all well out of focus.
	float crown = 0.17 + 0.16 * texture(specks, vec2(turn * 1.0, 0.31)).r + 0.05 * texture(specks, vec2(turn * 6.0, 0.7)).r;
	float leaves = texture(specks, vec2(turn * 9.0, height * 2.6)).r;
	color = mix(mix(vec3(0.16, 0.3, 0.1), vec3(0.5, 0.56, 0.2), leaves), color, smoothstep(crown - 0.03, crown + 0.02, height));
	float hedge = 0.075 + 0.01 * texture(specks, vec2(turn * 12.0, 0.1)).r;
	color = mix(vec3(0.09, 0.2, 0.07) * (0.7 + 0.9 * texture(specks, vec2(turn * 16.0, height * 5.0)).r), color, smoothstep(hedge - 0.012, hedge + 0.012, height));
	color = mix(mix(vec3(0.3, 0.48, 0.14), vec3(0.52, 0.62, 0.22), texture(specks, at * 0.02).r), color, smoothstep(-0.03, -0.005, height));
	COLOR = color * 1.25;
}
