shader_type spatial;
// What karts drive up on: broad slanted stripes between two bright lines.
#include "res://rink/disco.gdshaderinc"

uniform vec3 first : source_color = vec3(0.16, 0.07, 0.32);
uniform vec3 second : source_color = vec3(0.23, 0.1, 0.43);
uniform vec3 low_line : source_color = vec3(0.1, 0.85, 1.0);
uniform vec3 high_line : source_color = vec3(1.0, 0.2, 0.62);
uniform float top = 7.44;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float line(float gap, float half_width) {
	float blur = fwidth(gap) + 0.01;
	return 1.0 - smoothstep(half_width - blur, half_width + blur, abs(gap));
}

void fragment() {
	float wave = (UV.x + UV.y * 0.9) / 9.0;
	float soft = fwidth(wave) + 0.002;
	float saw = fract(wave);
	ALBEDO = mix(first, second, smoothstep(0.0, soft, saw) - smoothstep(0.5, 0.5 + soft, saw));
	EMISSION = low_line * line(UV.y - 1.0, 0.09) + high_line * line(UV.y - top + 0.3, 0.22) + high_line * 0.8 * line(UV.y - 3.4, 0.06);
	EMISSION += disco(at, TIME) * 0.55;
	ROUGHNESS = 0.5;
}
