shader_type spatial;
// Rows of little lights on a dark panel, blinking at their own pace.

uniform vec2 count = vec2(14.0, 18.0);

float random(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 at = UV * count;
	vec2 light = floor(at);
	float dice = random(light);
	float is_shelf = step(0.75, fract(at.y / 3.0));
	float dot_shape = 1.0 - smoothstep(0.18, 0.3, length(fract(at) - 0.5));
	float blink = step(0.45, fract(TIME * (0.3 + dice * 1.4) + dice * 7.0));
	vec3 color = dice < 0.6 ? vec3(0.1, 1.0, 0.45) : (dice < 0.85 ? vec3(0.15, 0.65, 1.0) : vec3(1.0, 0.35, 0.1));
	float lit = dot_shape * blink * step(0.35, random(light + 3.7)) * (1.0 - is_shelf);
	ALBEDO = mix(vec3(0.05, 0.055, 0.07), vec3(0.2, 0.22, 0.25), is_shelf);
	EMISSION = color * lit * 1.8;
	ROUGHNESS = 0.5;
}
