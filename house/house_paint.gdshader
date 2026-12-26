shader_type spatial;
// Everything in the house. Each corner knows its own paint, how rough that is, and what it is made of: 0 paint,
// 1 wood, 2 cloth, 3 something that glows, 4 knitted, 5 metal.

#include "house_light.gdshaderinc"

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying vec3 local;
varying vec3 local_facing;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	sun_seen = normalize((VIEW_MATRIX * vec4(TO_SUN, 0.0)).xyz);
	local = VERTEX;
	local_facing = abs(NORMAL);
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec3 color = COLOR.rgb;
	int stuff = int(UV.y + 0.5);
	vec2 at = local_facing.y > 0.6 ? local.xz : (local_facing.x > 0.6 ? local.zy : local.xy);
	if (stuff == 1) {
		float grain = texture(specks, at * vec2(0.014, 0.16)).r;
		color *= 0.68 + 0.42 * grain + 0.2 * texture(specks, at * vec2(0.04, 0.7)).r;
	} else if (stuff == 2) {
		color *= 0.74 + 0.5 * texture(specks, at * 0.35).r;
	} else if (stuff == 4) {
		color *= 0.8 + 0.3 * abs(sin(at.x * 5.0)) * (0.5 + 0.5 * sin(at.y * 9.0 + sin(at.x * 10.0)));
	}
	ALBEDO = color;
	EMISSION = stuff == 3 ? color * 1.3 : vec3(0.0);
	ROUGHNESS = UV.x;
	METALLIC = stuff == 5 ? 0.35 : 0.0;
}
