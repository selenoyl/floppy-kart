shader_type sky;
// The bit of sky at the top of the shaft.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;

void sky() {
	vec3 color = mix(vec3(0.95, 0.9, 0.78), vec3(0.42, 0.7, 0.98), smoothstep(0.1, 0.9, EYEDIR.y));
	if (EYEDIR.y > 0.05) {
		vec2 at = EYEDIR.xz / EYEDIR.y + TIME * 0.004;
		float puff = texture(specks, at * 0.05).r * 0.65 + texture(specks, at * 0.17 + 0.3).r * 0.35;
		color = mix(color, vec3(1.15, 1.12, 1.05), smoothstep(0.5, 0.64, puff));
	}
	COLOR = color * 1.25;
}
