shader_type spatial;
// Body paint with a crash test checkerboard printed on the chest and the back.

uniform vec3 paint : source_color = vec3(0.98, 0.78, 0.1);
uniform vec3 dark : source_color = vec3(0.12, 0.12, 0.13);
uniform vec3 light : source_color = vec3(0.95);
uniform float body_radius = 0.2;
uniform float square_size = 0.1;
uniform float marker_height = 0.02;
varying vec3 skin;

void vertex() {
	skin = VERTEX;
}

void fragment() {
	// Measured around the body, so the squares follow its curve.
	vec2 p = vec2(atan(skin.x, abs(skin.z)) * body_radius, skin.y - marker_height);
	vec2 soft = fwidth(skin.xy) + 0.0005;
	vec2 inside = 1.0 - smoothstep(vec2(square_size) - soft, vec2(square_size) + soft, abs(p));
	vec2 side = smoothstep(-soft, soft, p);
	float is_light = mix(side.y, 1.0 - side.y, 1.0 - side.x);
	ALBEDO = mix(paint, mix(dark, light, is_light), inside.x * inside.y);
	ROUGHNESS = 0.7;
}
