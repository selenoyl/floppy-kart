shader_type spatial;
// The floors of all four rooms.

#include "house_light.gdshaderinc"
#include "house_surfaces.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	sun_seen = normalize((VIEW_MATRIX * vec4(TO_SUN, 0.0)).xyz);
}

void fragment() {
	float rough;
	vec3 color = floor_color(world.xz, rough);
	float dark = floor_shade(world);
	ALBEDO = color * mix(0.55, 1.0, dark);
	AO = dark;
	ROUGHNESS = rough;
}
