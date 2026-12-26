shader_type spatial;
// The links of a tank's treads. Goes round as the tank drives.

uniform float rolled = 0.0;

varying vec3 at;
varying vec3 way;

void vertex() {
	at = VERTEX;
	way = NORMAL;
}

void fragment() {
	// The ends are cylinders on their side, the rest is a box.
	bool is_round = abs(at.y) < 0.29 && length(at.xz) < 0.405 && abs(way.y) < 0.99 && fract(abs(way.x)) > 0.0001;
	float along = is_round ? atan(at.x, at.z) * 0.4 : at.z * sign(way.y + 0.001);
	float link = fract((along - rolled) * 5.5);
	float gap = smoothstep(0.0, 0.12, link) * smoothstep(1.0, 0.88, link);
	ALBEDO = mix(vec3(0.02), vec3(0.13, 0.13, 0.12), gap);
	ROUGHNESS = 0.6;
	METALLIC = 0.3;
}
