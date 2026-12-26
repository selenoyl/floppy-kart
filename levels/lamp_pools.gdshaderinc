// How much of the lab's ceiling lamps' light lands here, from 0 to 1. The
// lamps hang in a grid, so this costs far less than real lights would.
float lamp_pools(vec2 at) {
	const vec2 GAP = vec2(73.0, 62.0);
	vec2 way = at - vec2(-205.0, -205.0);
	way -= GAP * round(way / GAP);
	way.y = max(abs(way.y) - 7.0, 0.0);
	return exp(-dot(way, way) / 330.0);
}
