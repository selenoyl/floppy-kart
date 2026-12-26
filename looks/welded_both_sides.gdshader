shader_type spatial;
render_mode cull_disabled;
// Many small things welded into one. Each corner knows its own paint: the color,
// how rough and how metallic it is, and how strongly it lights up by itself.

void fragment() {
	float shines = step(0.001, UV2.x);
	ALBEDO = COLOR.rgb * (1.0 - shines);
	EMISSION = COLOR.rgb * UV2.x;
	SPECULAR = 0.5 * (1.0 - shines);
	ROUGHNESS = UV.x;
	METALLIC = UV.y;
}
