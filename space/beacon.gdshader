shader_type spatial;
render_mode unshaded, shadows_disabled;
// Lamps that blink, each a little later than its neighbour.

uniform vec3 paint = vec3(2.2, 0.9, 0.2);
varying float turn;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	turn = (at.x + at.z) * 0.012;
}

void fragment() {
	float lit = smoothstep(0.55, 0.8, sin((TIME * 0.45 - turn) * TAU));
	ALBEDO = paint * (0.16 + lit);
}
