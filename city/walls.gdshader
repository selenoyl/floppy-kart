shader_type spatial;
// What the houses are made of. The alpha of each corner says which of these it is: concrete, plaster
// that has come off the bricks in places, wallpaper, floorboards, planks over a window, or bare bricks.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying vec3 world;
varying vec3 facing;
varying flat float stuff;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = abs((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	stuff = floor(COLOR.a * 5.0 + 0.5);
}

// The noise is different at every point, so this big are the blotches it makes.
float blotch(vec2 at, float size) {
	return texture(specks, at / (256.0 * size)).r;
}

vec3 bricks(vec2 at, float near, float grain) {
	vec2 brick = at / vec2(0.5, 0.19);
	brick.x += 0.5 * step(1.0, mod(brick.y, 2.0));
	float luck = fract(sin(dot(floor(brick), vec2(12.99, 78.23))) * 4375.85);
	vec2 edge = abs(fract(brick) - 0.5);
	float joint = max(smoothstep(0.42, 0.46, edge.x), smoothstep(0.36, 0.43, edge.y));
	vec3 color = mix(vec3(0.36, 0.13, 0.085), vec3(0.5, 0.215, 0.13), luck) * (0.8 + 0.4 * grain);
	return mix(vec3(0.37, 0.16, 0.11), mix(color, vec3(0.38, 0.33, 0.28), joint * 0.85), near);
}

void fragment() {
	vec2 at = facing.y > 0.5 ? world.xz : (facing.x > 0.5 ? world.zy : world.xy);
	vec3 paint = COLOR.rgb;
	float near = 1.0 - smoothstep(0.03, 0.16, max(fwidth(at.x), fwidth(at.y)));
	float broad = blotch(at + world.zx * 0.37, 2.4) * 0.5 + blotch(at, 0.8) * 0.3 + blotch(at + 3.0, 0.27) * 0.2;
	float grain = blotch(at, 0.05);
	vec3 color = paint * (0.78 + 0.34 * broad + 0.18 * (grain - 0.5));
	float shine = 0.95;
	if (stuff == 0.0 && world.y < 0.1 && world.y > 0.0 && facing.y > 0.5) {
		// Tiles downstairs, under a lot of dust.
		vec2 tile = world.xz / 0.62;
		float dark = mod(floor(tile.x) + floor(tile.y), 2.0);
		vec2 edge = abs(fract(tile) - 0.5);
		vec3 tiles = mix(vec3(0.43, 0.4, 0.34), vec3(0.2, 0.13, 0.11), dark) * (0.85 + 0.3 * blotch(floor(tile) * 13.0, 0.7));
		tiles *= 1.0 - 0.5 * smoothstep(0.46, 0.49, max(edge.x, edge.y));
		color = mix(tiles * (0.8 + 0.4 * broad), vec3(0.27, 0.24, 0.2) * (0.8 + 0.4 * grain), smoothstep(0.42, 0.66, broad) * 0.9);
	} else if (stuff == 1.0) {
		// Rain has washed soot down from the windows.
		color *= 1.0 - 0.28 * smoothstep(0.45, 0.95, blotch(at * vec2(1.0, 0.1), 0.4));
		float worn = broad + 0.03 * (grain - 0.5) + 0.12 * smoothstep(1.6, 0.0, world.y);
		float gone = smoothstep(0.69, 0.7, worn);
		float rim = smoothstep(0.66, 0.69, worn);
		color = mix(color * (1.0 - 0.25 * rim), bricks(at, near, grain), gone);
	} else if (stuff == 2.0) {
		float stripe = smoothstep(0.46, 0.54, abs(fract(at.x / 0.52) - 0.5) * 2.0);
		float dots = smoothstep(0.1, 0.07, length((fract(at / vec2(0.52, 0.4) + vec2(0.5, 0.0)) - 0.5) * vec2(0.52, 0.4)));
		vec3 paper = color * mix(1.0, 0.76, stripe * near);
		paper = mix(paper, color * 1.35, dots * near * 0.7);
		// Peels off and leaves bare plaster.
		color = mix(paper, vec3(0.5, 0.47, 0.42) * (0.8 + 0.4 * broad), smoothstep(0.66, 0.67, broad));
	} else if (stuff == 3.0) {
		float plank = at.y / 0.34;
		float luck = fract(sin(floor(plank) * 12.99) * 437.5);
		color *= 0.75 + 0.4 * luck;
		color *= 1.0 - 0.55 * near * smoothstep(0.44, 0.49, abs(fract(plank) - 0.5));
		color = mix(color, vec3(0.2, 0.18, 0.16), 0.5 * smoothstep(0.55, 0.8, broad));
		shine = 0.8;
	} else if (stuff == 4.0) {
		// Nailed on in a hurry.
		float plank = (at.y + 0.05 * sin(at.x * 1.3)) / 0.36;
		float luck = fract(sin(floor(plank) * 7.31) * 437.5);
		vec3 wood = mix(vec3(0.2, 0.125, 0.07), vec3(0.33, 0.22, 0.13), luck) * (0.8 + 0.4 * blotch(at * vec2(0.05, 1.0), 0.03));
		color = mix(wood, vec3(0.012), smoothstep(0.4, 0.44, abs(fract(plank) - 0.5)));
		color = mix(color, paint, step(paint.r + paint.g + paint.b, 0.05));
	} else if (stuff == 5.0) {
		color = bricks(at, near, grain);
	}
	// Dust on everything that lies flat, and dirt near the street.
	color = mix(color, vec3(0.33, 0.3, 0.26), step(0.6, facing.y) * step(0.0, NORMAL.y) * 0.25 * broad);
	color *= mix(0.72, 1.0, smoothstep(0.0, 0.9, world.y + 0.35 * broad));
	ALBEDO = color;
	ROUGHNESS = shine;
	SPECULAR = 0.15;
}
