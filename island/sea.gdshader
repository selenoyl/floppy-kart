shader_type spatial;
render_mode cull_disabled;
// Clear near the beach, deep blue further out, with foam rolling in. Knows the
// shape of the island, see IslandGround.shore.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 center = vec2(0.0, -60.0);
uniform float radius = 165.0;
uniform float span = 2.18;
uniform float cut = 1.46;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float shore(vec2 place) {
	vec2 gap = place - center;
	float by = clamp(atan(gap.x, -gap.y), -span, span);
	float half_width = 40.0 + 7.0 * cos(by * 6.5) + 9.0 * exp(-by * by * 9.0) + 1.6 * sin(by * 23.0) + 1.1 * sin(by * 41.0 + 1.0);
	// The channels, one on each side.
	float channel = 1.18 - 0.034 * abs(abs(gap.x) * cos(cut) + gap.y * sin(cut));
	float coast = length(gap - vec2(sin(by), -cos(by)) * radius) / half_width;
	float share = clamp(0.5 + (channel - coast) / 0.24, 0.0, 1.0);
	return mix(coast, channel, share) + 0.12 * share * (1.0 - share);
}

void fragment() {
	float ripple = texture(noise, at.xz * 0.03 + vec2(TIME * 0.012, TIME * 0.007)).r;
	float cross_ripple = texture(noise, at.xz * 0.021 - vec2(TIME * 0.009, TIME * 0.013)).r;
	float out_by = shore(at.xz) + (ripple - 0.5) * 0.03;
	float deep = smoothstep(0.95, 1.5, out_by);
	vec3 color = mix(vec3(0.2, 0.78, 0.74), vec3(0.03, 0.33, 0.56), deep);
	color += (smoothstep(0.56, 0.72, ripple * 0.5 + cross_ripple * 0.5)) * 0.16;
	// Rolls in, and fades as it gets there.
	float roll = fract(out_by * 9.0 + TIME * 0.12);
	float foam = smoothstep(0.86, 0.94, roll) * smoothstep(1.0, 0.96, roll) * smoothstep(1.13, 0.99, out_by) * smoothstep(0.35, 0.6, cross_ripple);
	foam = max(foam, smoothstep(0.975, 0.955, out_by + sin(TIME * 0.7) * 0.004) * step(0.93, out_by));
	ALBEDO = pow(mix(color, vec3(1.0), clamp(foam, 0.0, 0.9)), vec3(2.2));
	ALPHA = mix(0.5, 0.97, clamp(deep * 2.0 + foam, 0.0, 1.0));
	ROUGHNESS = 0.18;
	SPECULAR = 0.45;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((ripple - 0.5) * 0.35, 0.0, (cross_ripple - 0.5) * 0.35, 0.0)).xyz);
}
