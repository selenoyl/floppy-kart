shader_type spatial;
// A packed dirt road with ruts, hoof prints and drifts of sand at the edges.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;

void fragment() {
	// UV is across from 0 to 1, and metres along.
	vec2 at = vec2(UV.x * 15.0, UV.y);
	float side = abs(at.x - 7.5);
	float broad = texture(specks, at * vec2(0.03, 0.011)).r;
	float fine = texture(specks, at * 0.16).r;
	float streaks = texture(specks, at * vec2(0.4, 0.012)).r;
	vec3 color = mix(vec3(0.42, 0.24, 0.13), vec3(0.56, 0.34, 0.19), broad * 0.6 + streaks * 0.4) * (0.78 + 0.35 * fine);
	float bend = sin(at.y * 0.043) * 0.9 + sin(at.y * 0.117 + 2.0) * 0.35;
	float rut = 0.0;
	for (int i = 0; i < 4; i++) {
		float middle = (i < 2 ? -3.0 : 3.0) + (i % 2 == 0 ? -0.85 : 0.85) + bend;
		rut = max(rut, 1.0 - smoothstep(0.1, 0.42, abs(at.x - 7.5 - middle)));
	}
	color *= 1.0 - 0.24 * rut * (0.5 + broad);
	float drift = smoothstep(5.9, 7.6, side + (broad - 0.5) * 2.5);
	color = mix(color, vec3(0.84, 0.56, 0.32) * (0.82 + 0.25 * fine), drift * 0.85);
	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.12;
}
