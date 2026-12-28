shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_always, cull_disabled;
// Can't be seen itself, but the sea behind it isn't drawn. Lies over the inside of
// a boat, whose floor is lower than the water around it.

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
