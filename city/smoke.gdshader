shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, fog_disabled;
// A column of smoke far away. It leans with the wind and gets wider and thinner on its way up.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;

void fragment() {
	float up = 1.0 - UV.y;
	float lean = 0.22 * up * up;
	float half_wide = mix(0.05, 0.3, sqrt(up));
	float x = UV.x - 0.34 - lean;
	float slow = TIME * 0.012;
	float puff = texture(specks, vec2(x * 0.05, up * 0.07 - slow * 0.1)).r * 0.5 + texture(specks, vec2(x * 0.12, up * 0.17 - slow * 0.25)).r * 0.3 + texture(specks, vec2(x * 0.3, up * 0.42 - slow * 0.6)).r * 0.2;
	float body = 1.0 - smoothstep(half_wide * 0.35, half_wide, abs(x) + (puff - 0.5) * 0.2);
	ALBEDO = mix(vec3(0.09, 0.085, 0.09), vec3(0.4, 0.38, 0.37), up * 0.9 + (puff - 0.5) * 0.5);
	ALPHA = body * smoothstep(1.0, 0.55, up) * smoothstep(0.0, 0.06, up) * 0.85;
}
