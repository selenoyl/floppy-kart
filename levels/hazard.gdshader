shader_type spatial;
// Black and yellow warning stripes.

uniform vec3 paint : source_color = vec3(0.95, 0.75, 0.1);
uniform float stripe_length = 3.0;

void fragment() {
	float stripe = step(0.5, fract(UV.y / stripe_length + UV.x * 0.3));
	ALBEDO = mix(vec3(0.07), paint * 0.92, stripe);
	ROUGHNESS = 0.7;
}
