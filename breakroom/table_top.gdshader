shader_type spatial;
// A pool table's top with six holes cut in it.

uniform vec3 color : source_color = vec3(0.08, 0.4, 0.25);
uniform float roughness = 0.95;
uniform vec2 table = vec2(1.9, 1.0);
uniform float hole = 0.15;
varying vec3 skin;

void vertex() {
	skin = VERTEX;
}

void fragment() {
	vec2 at = abs(skin.xz);
	bool is_over_hole = distance(at, table) < hole || distance(at, vec2(0.0, table.y + 0.05)) < hole;
	if (is_over_hole) {
		discard;
	}
	ALBEDO = color;
	ROUGHNESS = roughness;
}
