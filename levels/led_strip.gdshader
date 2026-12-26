shader_type spatial;
render_mode unshaded, cull_disabled;
// Lights running along a strip or around a ring.

uniform vec3 paint : source_color = vec3(0.1, 0.75, 1.0);
// How many chasing lights fit in one unit of the strip, and along which side.
uniform float chasers = 0.05;
uniform bool is_ring = false;

void fragment() {
	float along = is_ring ? UV.x : UV.y;
	float chase = pow(fract(along * chasers - TIME * 0.7), 6.0);
	ALBEDO = paint * (0.45 + 1.3 * chase) + vec3(0.6) * chase;
}
