shader_type spatial;
// Six stripes that meet at a white button on top.

varying vec3 at;

void vertex() {
	at = normalize(VERTEX);
}

void fragment() {
	int stripe = int(floor(fract(atan(at.z, at.x) / TAU) * 6.0));
	vec3 color = stripe % 2 == 0 ? vec3(0.96, 0.95, 0.92) : stripe == 1 ? vec3(0.93, 0.2, 0.17) : stripe == 3 ? vec3(0.1, 0.45, 0.85) : vec3(1.0, 0.76, 0.12);
	color = mix(color, vec3(0.96, 0.95, 0.92), step(0.96, abs(at.y)));
	ALBEDO = pow(color, vec3(2.2));
	ROUGHNESS = 0.35;
}
