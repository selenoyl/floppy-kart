shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled;
// The flame behind an engine. It fades along its own height.

uniform vec3 paint = vec3(0.3, 0.75, 1.5);
varying float along;

void vertex() {
	along = UV.y;
}

void fragment() {
	float flicker = 0.9 + 0.1 * sin(TIME * 43.0 + along * 9.0);
	ALBEDO = paint * flicker;
	ALPHA = pow(clamp(along * 2.0, 0.0, 1.0), 2.0) * 0.55 * smoothstep(0.0, 0.6, abs(dot(normalize(NORMAL), VIEW)));
}
