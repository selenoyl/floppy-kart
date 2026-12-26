shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Where an acorn is about to land.

void fragment() {
	float away = length(UV - 0.5) * 2.0;
	float ring = smoothstep(0.74, 0.79, away) * (1.0 - smoothstep(0.94, 0.99, away));
	ALBEDO = mix(vec3(0.03, 0.015, 0.01), vec3(1.5, 0.75, 0.12), ring);
	ALPHA = clamp((1.0 - smoothstep(0.7, 0.8, away)) * 0.55 + ring * 0.95, 0.0, 1.0);
}
