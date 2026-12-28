shader_type spatial;
// Little mirrors, a few of them bright at any time.
#include "res://rink/disco.gdshaderinc"

void fragment() {
	vec2 cells = UV * vec2(44.0, 22.0);
	vec2 cell = floor(cells);
	vec2 off = abs(fract(cells) - 0.5);
	float seam = smoothstep(0.42, 0.47, max(off.x, off.y));
	float luck = disco_luck(cell);
	vec3 seen = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float flash = pow(0.5 + 0.5 * sin(TIME * 1.3 + luck * 60.0 + seen.x * 9.0), 24.0);
	vec3 tint = luck < 0.33 ? vec3(1.0, 0.45, 0.8) : luck < 0.66 ? vec3(0.45, 0.9, 1.0) : vec3(1.0, 0.95, 0.8);
	ALBEDO = mix(mix(vec3(0.45, 0.47, 0.55), vec3(0.85, 0.87, 0.95), fract(luck * 9.0)), vec3(0.12, 0.12, 0.16), seam);
	METALLIC = 0.4;
	ROUGHNESS = 0.2;
	EMISSION = tint * (0.12 + 1.5 * flash) * (1.0 - seam);
}
