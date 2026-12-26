shader_type spatial;
// A golf ball: white and dimpled, with a number so its roll can be seen.

uniform vec3 paint : source_color = vec3(0.93, 0.93, 0.9);
uniform vec3 band : source_color = vec3(0.85, 0.12, 0.1);
uniform float dimples = 9.0;
varying vec3 way;

void vertex() {
	way = normalize(VERTEX);
}

void fragment() {
	// Dimples laid out on the six sides of a cube, pushed out to the ball.
	vec3 far = abs(way);
	vec2 at = far.x > far.y && far.x > far.z ? way.yz / far.x : (far.y > far.z ? way.xz / far.y : way.xy / far.z);
	at = atan(at) * 1.2732 * dimples * 0.5;
	at.x += 0.5 * mod(floor(at.y), 2.0);
	vec2 cell = fract(at) - 0.5;
	float blur = max(fwidth(at.x), fwidth(at.y));
	float fade = 1.0 - smoothstep(0.25, 0.7, blur);
	float away = length(cell);
	float dent = (1.0 - smoothstep(0.3, 0.42, away)) * fade;
	float stripe = 1.0 - smoothstep(0.075, 0.095, abs(way.y));
	ALBEDO = mix(paint, band, stripe) * (1.0 - 0.2 * dent * (0.6 + 0.8 * (cell.y + 0.5)));
	ROUGHNESS = 0.3 + 0.2 * dent;
}
