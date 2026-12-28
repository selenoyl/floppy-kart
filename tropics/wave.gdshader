shader_type spatial;
render_mode cull_disabled;
// The wave that rolls up the beach. UV.y goes from its back, over the top, to
// the foot of its front.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

void fragment() {
	float streak = texture(noise, vec2(UV.x * 0.05, UV.y * 0.35 - TIME * 0.16)).r;
	float spray = texture(noise, vec2(UV.x * 0.13 + TIME * 0.05, UV.y * 0.8)).r;
	float foam = smoothstep(0.09, 0.02, abs(UV.y - 0.52) - (spray - 0.4) * 0.16);
	foam = max(foam, smoothstep(0.86, 0.97, UV.y + (spray - 0.5) * 0.3));
	foam = max(foam, smoothstep(0.6, 0.72, streak) * 0.55);
	// It ends in ragged foam at the back.
	float back = UV.y + (spray - 0.5) * 0.35;
	if (back < 0.07) {
		discard;
	}
	foam = max(foam, smoothstep(0.24, 0.12, back) * 0.9);
	vec3 color = mix(vec3(0.08, 0.5, 0.68), vec3(0.32, 0.88, 0.82), smoothstep(0.1, 0.6, UV.y));
	ALBEDO = pow(mix(color, vec3(1.0), clamp(foam, 0.0, 1.0)), vec3(2.2));
	ROUGHNESS = 0.2;
}
