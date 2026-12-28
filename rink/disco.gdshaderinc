// The spots of light a mirror ball throws around the hall. Each is a mirror on
// the ball, so they are small and round close by and long far away.

const vec3 BALL = vec3(0.0, 17.0, 0.0);
const float ROWS = 34.0;

float disco_luck(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 disco(vec3 world, float time) {
	vec3 way = normalize(world - BALL);
	float down = acos(clamp(way.y, -1.0, 1.0)) / PI * ROWS;
	float row = floor(down);
	float count = max(floor(sin((row + 0.5) / ROWS * PI) * ROWS * 2.0), 3.0);
	float around = (atan(way.z, way.x) / TAU + 0.5 + time * 0.012) * count;
	float cell = mod(floor(around), count);
	float luck = disco_luck(vec2(cell, row));
	vec2 off = vec2(fract(around), fract(down)) - 0.5;
	float spot = 1.0 - smoothstep(0.16, 0.28, length(off));
	spot *= step(0.62, luck);
	float kind = fract(luck * 17.0);
	vec3 color = kind < 0.4 ? vec3(1.0, 0.25, 0.65) : kind < 0.75 ? vec3(0.2, 0.85, 1.0) : vec3(1.0, 0.85, 0.35);
	return color * spot * (0.75 + 0.25 * sin(time * 1.7 + luck * 40.0));
}
