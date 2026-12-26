shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A ring on the ground that closes in on where a shell is about to land.

instance uniform float closing = 0.0;

void fragment() {
	float away = length(UV - 0.5) * 2.0;
	float outer = smoothstep(0.86, 0.89, away) * (1.0 - smoothstep(0.97, 1.0, away));
	float at = mix(0.9, 0.0, closing);
	float inner = smoothstep(at - 0.06, at - 0.03, away) * (1.0 - smoothstep(at + 0.03, at + 0.06, away));
	float cross_ = step(min(abs(UV.x - 0.5), abs(UV.y - 0.5)), 0.012) * step(away, 0.88);
	ALBEDO = vec3(1.0, 0.16, 0.06) * 1.4;
	ALPHA = clamp(outer + inner + cross_ * 0.6 + (1.0 - step(0.9, away)) * 0.22, 0.0, 1.0) * smoothstep(0.0, 0.1, closing);
}
