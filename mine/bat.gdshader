shader_type spatial;
render_mode unshaded, cull_disabled;
// Flaps. INSTANCE_CUSTOM.x is where in its flap a bat is, and y how hard.

void vertex() {
	float flap = sin(TIME * 26.0 + INSTANCE_CUSTOM.x * 17.0) * INSTANCE_CUSTOM.y;
	float far = abs(VERTEX.x);
	VERTEX.y += flap * far * 0.8 + (1.0 - INSTANCE_CUSTOM.y) * far * -0.2;
	VERTEX.x *= mix(0.35, 1.0, INSTANCE_CUSTOM.y);
}

void fragment() {
	ALBEDO = vec3(0.045, 0.03, 0.055);
}
