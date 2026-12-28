shader_type spatial;
// Wet sand, dry sand and grass by how high it is, dirt where people drive.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

uniform vec2 runway;

varying vec3 at;
varying vec3 up;

void vertex() {
	at = VERTEX;
	up = NORMAL;
}

void fragment() {
	float big = texture(noise, at.xz * 0.011).r;
	float small = texture(noise, at.xz * 0.09).r;
	float fine = texture(noise, at.xz * 0.45).r;
	vec3 sand = mix(vec3(0.9, 0.76, 0.5), vec3(0.98, 0.88, 0.64), small);
	sand *= mix(0.72, 1.0, smoothstep(0.05, 0.4, at.y + (small - 0.5) * 0.25));
	vec3 grass = mix(vec3(0.38, 0.58, 0.23), vec3(0.53, 0.69, 0.29), smoothstep(0.3, 0.7, big * 0.6 + small * 0.4));
	grass *= 0.86 + 0.28 * fine;
	vec3 color = mix(sand, grass, smoothstep(1.45, 1.75, at.y + (small - 0.5) * 0.9));
	vec3 dirt = mix(vec3(0.7, 0.56, 0.4), vec3(0.8, 0.67, 0.5), small) * (0.92 + 0.16 * fine);
	float worn = max(smoothstep(0.35, 0.65, COLOR.r + (small - 0.5) * 0.6), smoothstep(0.35, 0.7, COLOR.g + (small - 0.5) * 0.7) * 0.85);
	color = mix(color, dirt, worn * smoothstep(0.9, 1.4, at.y));
	// Rolled flat, with a white line down the middle.
	vec3 strip = mix(vec3(0.62, 0.6, 0.55), vec3(0.72, 0.7, 0.64), small) * (0.94 + 0.12 * fine);
	float line = step(abs(at.z - runway.y), 0.35) * step(0.5, fract((at.x - runway.x) / 9.0));
	strip = mix(strip, vec3(0.95), line * 0.8);
	color = mix(color, strip, smoothstep(0.35, 0.65, COLOR.b + (small - 0.5) * 0.3));
	vec3 rock = mix(vec3(0.42, 0.36, 0.3), vec3(0.6, 0.53, 0.44), fine);
	color = mix(color, rock, 1.0 - smoothstep(0.84, 0.9, up.y + (small - 0.5) * 0.06));
	ALBEDO = pow(color, vec3(2.2));
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
