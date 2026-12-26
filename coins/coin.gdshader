shader_type spatial;
// A coin that turns by itself, with a wrench and a bolt stamped on both sides.

uniform sampler2D art : filter_linear_mipmap, repeat_disable;
uniform float turns_per_second = 0.45;
varying vec3 stamp;

void vertex() {
	stamp = VERTEX;
	float angle = TIME * TAU * turns_per_second + float(INSTANCE_ID) * 0.35;
	mat2 turn = mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle)));
	VERTEX.xz = turn * VERTEX.xz;
	NORMAL.xz = turn * NORMAL.xz;
}

void fragment() {
	float out_from = length(stamp.xy);
	// Read the same way round from the back.
	vec2 at = vec2(stamp.x * sign(stamp.z), -stamp.y) / 0.52 + 0.5;
	float tools = texture(art, at).r * step(out_from, 0.178);
	float rim = smoothstep(0.178, 0.183, out_from) * (1.0 - smoothstep(0.196, 0.201, out_from));
	float pressed = max(tools, rim * 0.55);
	ALBEDO = COLOR.rgb * mix(1.12, 0.12, pressed);
	EMISSION = COLOR.rgb * 0.28 * (1.0 - pressed);
	METALLIC = 0.3;
	ROUGHNESS = 0.3;
}
