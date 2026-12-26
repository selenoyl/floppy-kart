shader_type spatial;
// A coin that turns by itself, stamped with a crash test marker.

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
	float quarter = step(0.0, stamp.x * stamp.y);
	float marker = step(out_from, 0.17) * mix(0.55, 1.15, quarter);
	float ring = step(0.17, out_from) * step(out_from, 0.215) * 0.7;
	ALBEDO = COLOR.rgb * max(marker, max(ring, step(0.215, out_from)));
	EMISSION = COLOR.rgb * 0.28;
	METALLIC = 0.3;
	ROUGHNESS = 0.3;
}
