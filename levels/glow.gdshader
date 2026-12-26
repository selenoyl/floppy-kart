shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// A see-through shimmer: a curtain of light around boost pads, and a halo
// around boosting karts.

uniform vec3 paint : source_color = vec3(0.15, 0.6, 1.0);
uniform float strength = 1.0;
// Curtains fade upwards. Halos are brightest at their outline.
uniform bool is_halo = false;
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float wave = 0.6 + 0.4 * sin(at.x * 7.0 + at.z * 9.0 - at.y * 5.0 + TIME * 11.0) * sin(at.z * 4.0 + TIME * 6.0);
	float shape = is_halo ? pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2) : pow(UV2.y, 1.8);
	ALBEDO = paint * wave * shape * strength;
}
