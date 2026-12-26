shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A soft beam of light under a lamp, for a cone.

uniform vec3 color : source_color = vec3(1.0, 0.75, 0.42);
uniform float strength = 0.16;

void fragment() {
	// Fades out downwards, and towards the sides.
	float down = 1.0 - UV.y * 2.0;
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = color * strength * pow(clamp(down, 0.0, 1.0), 1.4) * facing * facing;
}
