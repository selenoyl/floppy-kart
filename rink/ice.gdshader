shader_type spatial;
// Pale blue ice with scratches, lines round the lane, and disco lights.
#include "res://rink/disco.gdshaderinc"

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 bowl = vec2(46.0, 70.0);
uniform float bend = 24.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// How far outside the top of the walls, less than nothing inside.
float outside(vec2 place) {
	vec2 over = abs(place) - bowl + bend;
	return length(max(over, 0.0)) + min(max(over.x, over.y), 0.0) - bend;
}

float line(float gap, float half_width) {
	float blur = fwidth(gap) + 0.01;
	return 1.0 - smoothstep(half_width - blur, half_width + blur, abs(gap));
}

void fragment() {
	vec2 place = at.xz;
	float big = texture(noise, place / 160.0).r;
	vec3 color = mix(vec3(0.6, 0.76, 0.92), vec3(0.72, 0.86, 0.97), smoothstep(0.2, 0.8, big));
	// Long thin marks of skates, two ways.
	float marks = smoothstep(0.62, 0.8, texture(noise, vec2(place.x / 1.3, place.y / 41.0) + big * 0.2).r);
	marks += smoothstep(0.62, 0.8, texture(noise, vec2(place.x / 37.0, place.y / 1.7) + big * 0.3).r);
	color += 0.07 * marks;
	// Shines towards the far side, like something wet.
	float low = 1.0 - clamp(dot(normalize(VIEW), NORMAL), 0.0, 1.0);
	color = mix(color, vec3(0.86, 0.8, 1.0), 0.45 * low * low * low);
	float gap = outside(place);
	color = mix(color, vec3(0.95, 0.12, 0.5), line(gap + 10.6, 0.35) * 0.85);
	color = mix(color, vec3(0.05, 0.6, 0.85), line(gap + 11.8, 0.2) * 0.85);
	color = mix(color, vec3(0.95, 0.12, 0.5), line(gap + 24.0, 0.2) * step(0.45, fract((place.x + place.y) / 4.0)) * 0.8);
	ALBEDO = color;
	EMISSION = disco(at, TIME) * 0.75;
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
}
