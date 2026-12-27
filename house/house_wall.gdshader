shader_type spatial;
// Walls, ceilings and skirting boards. What the wallpaper is depends on the room.

#include "house_light.gdshaderinc"
#include "house_surfaces.gdshaderinc"

varying vec3 facing;

const vec3 GLOSS = vec3(0.8, 0.78, 0.72);

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	sun_seen = normalize((VIEW_MATRIX * vec4(TO_SUN, 0.0)).xyz);
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	float rough = 0.85;
	vec3 color;
	float y = world.y;
	// A bit out from the wall, so as to know which room it is seen from.
	vec3 room = world + facing * 3.0;
	float x = abs(facing.x) > 0.5 ? world.z : world.x;
	float fuzz = texture(specks, vec2(x, y) * 0.06).r;
	if (facing.y < -0.5 && y > 60.0) {
		color = vec3(0.84, 0.82, 0.77) * (0.92 + 0.1 * texture(specks, world.xz * 0.05).r);
	} else if (abs(facing.y) > 0.5) {
		color = GLOSS;
		rough = 0.35;
	} else if (room.z > 6.0 && room.x < 20.0) {
		// The living room: sage panels below, warm paper with thin stripes above.
		float stripe = step(0.5, fract(x / 9.0));
		color = mix(vec3(0.74, 0.58, 0.38), vec3(0.79, 0.65, 0.45), stripe);
		if (y < 29.0) {
			vec2 panel = abs(vec2(fract(x / 26.0) - 0.5, (y - 16.5) / 22.0));
			float frame = max(panel.x * 26.0 - 10.5, panel.y * 22.0 - 8.5);
			color = vec3(0.3, 0.42, 0.33) * (1.0 - 0.3 * (step(-0.35, frame) - step(0.35, frame)));
			rough = 0.45;
		}
		color = mix(color, GLOSS, step(29.0, y) * step(y, 31.0));
	} else if (room.z > 6.0) {
		color = vec3(0.82, 0.68, 0.36);
		if (y > 31.0 && y < 47.0 && (world.z > 200.0 || world.x < 30.0)) {
			vec2 tile = vec2(x, y - 31.0) / vec2(6.8, 4.0);
			tile.x += 0.5 * mod(floor(tile.y), 2.0);
			color = vec3(0.8, 0.84, 0.8) * (0.9 + 0.12 * dice(floor(tile)));
			color = mix(color, vec3(0.5, 0.52, 0.48), max(line_at(tile.x * 6.8, 6.8, 0.2), line_at(tile.y * 4.0, 4.0, 0.2)));
			rough = 0.18;
		}
	} else if (room.x < 48.0) {
		// The bedroom: evening blue with stars.
		color = vec3(0.17, 0.32, 0.5);
		vec2 cell = floor(vec2(x, y) / 11.0);
		vec2 off = fract(vec2(x, y) / 11.0) - 0.5 - (vec2(dice(cell), dice(cell + 4.0)) - 0.5) * 0.5;
		float angle = atan(off.x, off.y);
		float star = length(off) * 11.0 - (0.65 + 0.35 * cos(angle * 5.0)) * (0.7 + 0.8 * dice(cell + 9.0));
		color = mix(color, vec3(0.9, 0.78, 0.42), 1.0 - smoothstep(0.0, fwidth(x) + fwidth(y) + 0.05, star));
		color = mix(color, GLOSS, step(26.0, y) * step(y, 28.0));
		color = mix(color, vec3(0.74, 0.7, 0.6), step(y, 26.0));
	} else {
		color = vec3(0.78, 0.8, 0.74);
		if (y < 34.0) {
			color = vec3(0.38, 0.62, 0.56) * (1.0 - 0.3 * line_at(x, 3.4, 0.25));
			rough = 0.4;
		}
		color = mix(color, GLOSS, step(34.0, y) * step(y, 36.0));
	}
	color *= 0.92 + 0.14 * fuzz;
	if (abs(facing.y) < 0.5) {
		// Skirting boards and a cornice.
		float trim = max(step(y, 5.0), step(82.0, y));
		color = mix(color, GLOSS * (1.0 - 0.35 * line_at(y, 4.2, 0.2)), trim);
		rough = mix(rough, 0.35, trim);
		color *= mix(0.74, 1.0, smoothstep(0.0, 14.0, y)) * mix(0.88, 1.0, smoothstep(85.0, 74.0, y));
	}
	ALBEDO = color;
	ROUGHNESS = rough;
}
