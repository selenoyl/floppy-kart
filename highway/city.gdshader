shader_type spatial;
// Office blocks, with whoever is still at work. Windows go by where in the world they are.

uniform vec3 concrete : source_color = vec3(0.2, 0.2, 0.25);
uniform vec2 window = vec2(3.1, 3.6);
varying vec3 world;
varying vec3 facing;
varying flat float number;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 at = MODEL_MATRIX[3].xyz;
	number = fract(sin(dot(at.xz, vec2(3.17, 7.31))) * 437.5);
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void fragment() {
	vec3 color = concrete * (0.75 + 0.5 * number);
	vec3 glow = vec3(0.0);
	if (abs(facing.y) < 0.5) {
		vec2 at = vec2(abs(facing.x) > 0.5 ? world.z : world.x, world.y + 0.4);
		vec2 cell = floor(at / window);
		vec2 inside = fract(at / window);
		float side = abs(facing.x) > 0.5 ? sign(facing.x) : 2.0 + sign(facing.z);
		float luck = hash(vec3(cell, side + number * 17.0));
		// Some floors are all lit, or all dark.
		float floor_luck = hash(vec3(cell.y, number, 5.0));
		float is_lit = step(0.66 - 0.35 * step(0.8, floor_luck), luck) * step(0.12, floor_luck);
		vec2 soft = fwidth(at / window) + 0.001;
		vec2 low = smoothstep(vec2(0.16, 0.2) - soft, vec2(0.16, 0.2) + soft, inside);
		vec2 high = 1.0 - smoothstep(vec2(0.84, 0.82) - soft, vec2(0.84, 0.82) + soft, inside);
		float pane = low.x * low.y * high.x * high.y * step(1.0, cell.y);
		// Too far away to tell windows apart.
		float far = smoothstep(0.35, 0.9, max(soft.x, soft.y));
		pane = mix(pane, 0.42, far);
		is_lit = mix(is_lit, 0.33, far);
		vec3 lamp = mix(vec3(1.0, 0.72, 0.36), vec3(0.75, 0.86, 1.0), step(0.75, fract(luck * 31.0)));
		color = mix(color, vec3(0.05, 0.06, 0.1), pane);
		glow = lamp * pane * is_lit * (0.45 + 0.5 * fract(luck * 91.0));
	}
	ALBEDO = color;
	EMISSION = glow;
	ROUGHNESS = 0.8;
}
