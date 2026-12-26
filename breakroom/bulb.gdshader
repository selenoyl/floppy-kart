shader_type spatial;
render_mode unshaded, shadows_disabled;
// Bulbs on a sign that light up one after another.

uniform vec3 color : source_color = vec3(1.0, 0.8, 0.4);
uniform float turn = 0.0;

void fragment() {
	float on = smoothstep(0.35, 0.65, fract(turn - TIME * 0.9));
	ALBEDO = color * mix(1.7, 0.35, on);
}
