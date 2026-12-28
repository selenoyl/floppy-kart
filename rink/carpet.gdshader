shader_type spatial;
// The carpet every arcade had: squiggles, rings and triangles on dark blue.
#include "res://rink/disco.gdshaderinc"

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float edge(float gap) {
	float blur = max(fwidth(gap), 0.01);
	return 1.0 - smoothstep(-blur, blur, gap);
}

void fragment() {
	vec2 cell = floor(at.xz / 1.6);
	vec2 in_cell = fract(at.xz / 1.6) - 0.5;
	float luck = disco_luck(cell);
	float turn = luck * TAU * 3.0;
	in_cell = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * in_cell;
	float kind = fract(luck * 7.0);
	float shape;
	if (kind < 0.33) {
		shape = edge(abs(length(in_cell) - 0.2) - 0.045);
	} else if (kind < 0.66) {
		shape = edge(abs(in_cell.y - 0.09 * sin(in_cell.x * 24.0)) - 0.035) * step(abs(in_cell.x), 0.32);
	} else {
		float side = max(abs(in_cell.x) * 0.866 + in_cell.y * 0.5, -in_cell.y) - 0.15;
		shape = edge(abs(side) - 0.035);
	}
	float tone = fract(luck * 31.0);
	vec3 paint = tone < 0.3 ? vec3(1.0, 0.2, 0.55) : tone < 0.6 ? vec3(0.1, 0.8, 0.85) : tone < 0.8 ? vec3(1.0, 0.75, 0.15) : vec3(0.55, 0.3, 0.95);
	// Far away it would only flicker.
	shape *= 1.0 - smoothstep(0.15, 0.5, fwidth(at.x) + fwidth(at.z));
	ALBEDO = mix(vec3(0.045, 0.04, 0.16), paint, shape * 0.85);
	EMISSION = disco(at, TIME) * 0.35;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
