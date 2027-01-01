shader_type spatial;
// Cobbled streets with pavements and tram rails, the town square, and dirt between the houses. Everything
// is where CityShell builds it: the streets run along x at 0 and 46 meters, and along z at 30 and 84.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// The noise is different at every point, so this big are the blotches it makes.
float blotch(vec2 at, float size) {
	return texture(specks, at / (256.0 * size)).r;
}

float luck_of(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.99, 78.23))) * 4375.85);
}

void fragment() {
	vec2 at = world.xz;
	vec2 half_at = abs(at);
	float blur = max(fwidth(at.x), fwidth(at.y));
	float near = 1.0 - smoothstep(0.05, 0.3, blur);
	float broad = blotch(at, 7.0) * 0.5 + blotch(at + 9.0, 2.3) * 0.3 + blotch(at + 4.0, 0.7) * 0.2;
	float fine = blotch(at, 0.35);
	float grit = blotch(at, 0.05);
	// How far into a street this is. Pavements along both sides of each.
	float main = 7.0 - half_at.y;
	float others = max(5.0 - abs(half_at.y - 46.0), max(6.0 - abs(half_at.x - 30.0), 5.0 - abs(half_at.x - 84.0)));
	float square = min(24.0 - half_at.x, 20.0 - half_at.y);
	float inside = max(max(main, others), square);
	inside = min(inside, 102.0 - half_at.x + step(41.0, half_at.y) * 99.0);

	vec3 dirt = mix(vec3(0.2, 0.165, 0.13), vec3(0.32, 0.275, 0.22), broad) * (0.8 + 0.3 * fine + 0.25 * (grit - 0.5));
	// Cobbles, one row shifted against the next.
	vec2 stone = at / vec2(0.46, 0.34);
	stone.x += 0.5 * step(1.0, mod(stone.y, 2.0));
	float luck = luck_of(floor(stone));
	vec2 edge = abs(fract(stone) - 0.5);
	float joint = smoothstep(0.36, 0.47, max(edge.x, edge.y * 1.02));
	vec3 cobbles = mix(vec3(0.17, 0.165, 0.17), vec3(0.27, 0.26, 0.25), luck) * (0.85 + 0.3 * fine);
	cobbles = mix(vec3(0.19, 0.185, 0.18) * (0.85 + 0.3 * fine), mix(cobbles, vec3(0.1, 0.09, 0.08), joint), near);
	// Slabs.
	vec2 slab = at / 0.9;
	float tile = luck_of(floor(slab) + 7.0);
	vec2 rim = abs(fract(slab) - 0.5);
	float gap = smoothstep(0.455, 0.485, max(rim.x, rim.y));
	vec3 slabs = mix(vec3(0.34, 0.325, 0.3), vec3(0.42, 0.4, 0.365), tile) * (0.85 + 0.25 * fine);
	slabs = mix(vec3(0.37, 0.355, 0.325) * (0.85 + 0.25 * fine), mix(slabs, vec3(0.15, 0.14, 0.12), gap), near);
	// Rings of two colors around the fountain.
	float ring = length(at);
	vec3 plaza = slabs * mix(vec3(1.0), vec3(0.72, 0.62, 0.55), step(0.5, fract(ring / 6.0)) * step(ring, 21.0));

	float curb = smoothstep(2.0, 1.97, inside) * smoothstep(1.77, 1.8, inside);
	vec3 color = mix(slabs, cobbles, smoothstep(1.97, 2.0, inside));
	color = mix(color, vec3(0.47, 0.455, 0.42) * (0.85 + 0.3 * fine), curb);
	color = mix(color, vec3(0.05), smoothstep(2.1, 2.0, inside) * step(2.0, inside) * 0.5);
	// Rails for the trams along the main street.
	float rail = abs(abs(half_at.y - 2.4) - 0.72);
	float line = smoothstep(0.075 + blur, 0.055, rail) * step(half_at.y, 4.0);
	color = mix(color, vec3(0.33, 0.27, 0.22), line * 0.85);
	color = mix(color, plaza, step(0.0, square) * step(main, 0.0));
	color = mix(dirt, color, smoothstep(-0.02, 0.02, inside));
	// Bricks and dust from the houses, thickest next to them.
	float dust = smoothstep(0.5, 0.8, broad + 0.15 * (fine - 0.5) + 0.2 * smoothstep(3.5, 0.0, inside));
	color = mix(color, vec3(0.36, 0.3, 0.245) * (0.75 + 0.5 * grit), dust * 0.75);
	// Scorched where the bombs fell.
	float burnt = smoothstep(0.1, -0.35, world.y) ;
	color = mix(color, dirt * 0.5, smoothstep(0.03, 0.12, abs(world.y)) * 0.85);
	color *= 1.0 - 0.55 * burnt;
	// Puddles in the ruts.
	float wet = smoothstep(0.76, 0.775, blotch(at + 37.0, 3.2) * 0.75 + blotch(at, 0.8) * 0.25) * smoothstep(0.03, 0.0, abs(world.y));
	color *= 1.0 - 0.45 * wet;
	ALBEDO = color;
	ROUGHNESS = mix(0.95, 0.12, wet);
	SPECULAR = mix(0.15, 0.6, wet);
}
