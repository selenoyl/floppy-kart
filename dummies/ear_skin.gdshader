shader_type spatial;
// The knobs on the sides of the head, with a plus on the outside.

uniform vec3 dark : source_color = vec3(0.12, 0.12, 0.13);
uniform vec3 light : source_color = vec3(0.95);
uniform float marker_radius = 0.042;
// Half the length and half the width of each stroke.
uniform vec2 stroke = vec2(0.026, 0.0075);
varying vec3 skin;

float box(vec2 p, vec2 size, float soft) {
	vec2 past = abs(p) - size;
	return 1.0 - smoothstep(-soft, soft, max(past.x, past.y));
}

void vertex() {
	skin = VERTEX;
}

void fragment() {
	vec2 p = skin.zy;
	float soft = max(fwidth(p.x), fwidth(p.y)) * 0.7 + 0.0003;
	float inside = 1.0 - smoothstep(marker_radius - soft, marker_radius + soft, length(p));
	float plus = max(box(p, stroke, soft), box(p, stroke.yx, soft));
	ALBEDO = mix(dark, light, inside * (1.0 - plus));
	ROUGHNESS = 0.7;
}
