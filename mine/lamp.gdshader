shader_type spatial;
render_mode unshaded;
// Every lamp in the mine. They all hang on the same wire.

uniform float power = 1.0;

void fragment() {
	ALBEDO = mix(vec3(0.10, 0.07, 0.05), vec3(2.6, 1.75, 0.8), power);
}
