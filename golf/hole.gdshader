shader_type spatial;
render_mode unshaded;
// A flat disc that looks like a deep cup with a white lining.

uniform float depth = 1.6;
varying vec3 from;
varying vec3 at;

void vertex() {
	at = VERTEX;
	from = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec2 spot = at.xz;
	vec3 way = normalize(at - from);
	// Where the line of sight meets the side of a cup one metre across.
	float a = max(dot(way.xz, way.xz), 0.0001);
	float b = dot(spot, way.xz);
	float c = dot(spot, spot) - 1.0;
	float side = (-b + sqrt(max(b * b - a * c, 0.0))) / a;
	float down = -way.y * side;
	float deep = clamp(down / depth, 0.0, 1.0);
	vec3 lining = mix(vec3(0.75, 0.76, 0.72), vec3(0.03, 0.04, 0.04), pow(deep, 0.6));
	ALBEDO = lining;
}
