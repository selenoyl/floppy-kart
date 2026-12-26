shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled;
// A laser as thick as a leg, hot in the middle.

uniform vec3 paint = vec3(1.6, 0.25, 0.12);

void fragment() {
	float middle = abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = mix(paint, vec3(2.2, 1.7, 1.3), smoothstep(0.75, 0.95, middle));
	ALPHA = smoothstep(0.0, 0.5, middle);
}
