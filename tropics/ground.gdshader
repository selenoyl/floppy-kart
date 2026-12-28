shader_type spatial;
// Wet sand, dry sand and grass by how high it is, and black rock around the
// volcano. The verges of the road use it too, so only the place counts.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 peak;
uniform float ash_from = 34.0;

varying vec3 at;
varying vec3 up;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	float big = texture(noise, at.xz * 0.011).r;
	float small = texture(noise, at.xz * 0.09).r;
	float fine = texture(noise, at.xz * 0.45).r;
	vec3 sand = mix(vec3(0.93, 0.8, 0.55), vec3(1.0, 0.91, 0.69), small);
	// Little ridges the wind makes.
	sand *= 0.96 + 0.06 * sin(at.z * 3.1 + big * 26.0 + small * 5.0);
	sand *= mix(0.7, 1.0, smoothstep(0.05, 0.5, at.y + (small - 0.5) * 0.3));
	vec3 grass = mix(vec3(0.24, 0.52, 0.2), vec3(0.46, 0.7, 0.26), smoothstep(0.3, 0.7, big * 0.6 + small * 0.4));
	grass *= 0.86 + 0.28 * fine;
	vec3 color = mix(sand, grass, smoothstep(2.35, 3.1, at.y + (small - 0.5) * 1.5 + (big - 0.5) * 1.2));
	vec3 rock = mix(vec3(0.42, 0.36, 0.31), vec3(0.58, 0.51, 0.43), fine);
	color = mix(color, rock, (1.0 - smoothstep(0.74, 0.82, up.y + (small - 0.5) * 0.08)) * smoothstep(0.6, 1.6, at.y));
	vec3 ash = mix(vec3(0.15, 0.13, 0.14), vec3(0.3, 0.25, 0.25), fine * 0.6 + small * 0.4);
	color = mix(color, ash, smoothstep(ash_from - 4.0, ash_from + 6.0, at.y + (small - 0.5) * 9.0 + (big - 0.5) * 8.0));
	ALBEDO = pow(color, vec3(2.2));
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
