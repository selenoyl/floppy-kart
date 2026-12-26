shader_type spatial;
// Rulers standing on their long side, which keep karts on the furniture.

#include "house_light.gdshaderinc"
#include "house_surfaces.gdshaderinc"

const float RULER = 12.0;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	sun_seen = normalize((VIEW_MATRIX * vec4(TO_SUN, 0.0)).xyz);
}

void fragment() {
	float which = floor(UV.y / RULER);
	float at = fract(UV.y / RULER) * RULER;
	float pick = dice(vec2(which, 9.0));
	vec3 paint = pick < 0.45 ? vec3(0.78, 0.55, 0.2) : (pick < 0.62 ? vec3(0.72, 0.16, 0.1) : (pick < 0.8 ? vec3(0.14, 0.42, 0.56) : vec3(0.84, 0.82, 0.74)));
	float grain = texture(specks, vec2(UV.y * 0.015, UV.x * 0.3 + which * 0.31)).r;
	vec3 color = paint * (0.84 + 0.24 * grain);
	// A mark every centimeter, which is a long way in here.
	float edge = min(UV.x, 1.0 - UV.x);
	float number = floor(at / 0.4 + 0.5);
	float tall = mod(number, 5.0) < 0.5 ? 0.36 : 0.2;
	float mark = line_at(at, 0.4, 0.07) * step(edge, tall) * step(0.3, at) * step(at, RULER - 0.3);
	color = mix(color, vec3(0.06, 0.05, 0.05), mark * 0.85);
	color *= 1.0 - 0.7 * step(min(at, RULER - at), 0.06);
	ALBEDO = color;
	ROUGHNESS = 0.4;
}
