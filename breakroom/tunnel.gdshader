shader_type spatial;
// The way out to a race, which disappears into the dark.

uniform vec3 color : source_color = vec3(0.3, 0.31, 0.34);
/** Where along X it starts to get dark, and where there is nothing left to see. */
uniform float light_until = 15.5;
uniform float dark_from = 19.5;
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float light = 1.0 - smoothstep(light_until, dark_from, place.x);
	ALBEDO = color * light * light;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
