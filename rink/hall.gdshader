shader_type spatial;
// The walls of the hall: dark, with bright tubes all the way round.
#include "res://rink/disco.gdshaderinc"

uniform vec3 paint : source_color = vec3(0.1, 0.05, 0.2);

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float line(float gap, float half_width) {
	float blur = fwidth(gap) + 0.01;
	return 1.0 - smoothstep(half_width - blur, half_width + blur, abs(gap));
}

void fragment() {
	ALBEDO = paint;
	EMISSION = vec3(1.0, 0.2, 0.62) * line(UV.y - 13.2, 0.1) + vec3(0.1, 0.85, 1.0) * line(UV.y - 13.7, 0.1) + vec3(0.6, 0.35, 1.0) * line(UV.y - 21.2, 0.12);
	EMISSION += disco(at, TIME) * 0.5;
	ROUGHNESS = 0.9;
}
