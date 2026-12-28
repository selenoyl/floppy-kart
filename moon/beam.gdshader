shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled;
// The light under a flying saucer, with rings going up in it.

instance uniform float strength = 0.0;

void fragment() {
	float middle = abs(dot(normalize(NORMAL), VIEW));
	float rings = smoothstep(0.7, 0.95, sin((UV.y * 2.0 * 9.0 + TIME * 2.2) * 6.2832 * 0.5) * 0.5 + 0.5);
	ALBEDO = vec3(0.25, 1.3, 0.45) * (0.55 + 0.7 * rings);
	ALPHA = smoothstep(0.0, 0.6, middle) * 0.42 * strength;
}
