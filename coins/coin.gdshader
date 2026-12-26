shader_type spatial;
// A coin that turns by itself, stamped with a dummy's face.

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
	vec2 at = vec2(abs(stamp.x), stamp.y);
	// Two beady eyes, a flat smile and a rim.
	float eye = 1.0 - smoothstep(0.85, 1.0, length((at - vec2(0.066, 0.045)) / vec2(0.034, 0.05)));
	float bend = stamp.y + 0.085 - at.x * at.x * 3.5;
	float smile = (1.0 - smoothstep(0.011, 0.015, abs(bend))) * step(at.x, 0.1);
	float rim = smoothstep(0.178, 0.183, out_from) * (1.0 - smoothstep(0.196, 0.201, out_from));
	float pressed = max(max(eye, smile), rim * 0.55);
	ALBEDO = COLOR.rgb * mix(1.12, 0.12, pressed);
	EMISSION = COLOR.rgb * 0.28 * (1.0 - pressed);
	METALLIC = 0.3;
	ROUGHNESS = 0.3;
}
