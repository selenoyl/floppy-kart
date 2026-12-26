shader_type spatial;
// The knobs on the sides of the head, with a crash test marker on the outside.

uniform vec3 dark : source_color = vec3(0.12, 0.12, 0.13);
uniform vec3 light : source_color = vec3(0.95);
uniform float marker_radius = 0.041;
varying vec3 skin;

void vertex() {
	skin = VERTEX;
}

void fragment() {
	vec2 soft = fwidth(skin.yz) + 0.0003;
	vec2 side = smoothstep(-soft, soft, skin.yz);
	float is_light = mix(side.y, 1.0 - side.y, side.x);
	float inside = 1.0 - smoothstep(marker_radius - soft.x, marker_radius + soft.x, length(skin.yz));
	ALBEDO = mix(dark, light, is_light * inside);
	ROUGHNESS = 0.7;
}
