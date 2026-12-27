// What the floors in the four rooms look like. The road over them uses the same, so that it blends in.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;

float dice(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// 1 on a line around a whole number of steps, as wide as given.
float line_at(float at, float every, float wide) {
	float off = abs(fract(at / every + 0.5) - 0.5) * every;
	float blur = fwidth(at) + 0.0001;
	return (1.0 - smoothstep(wide * 0.5, wide * 0.5 + blur, off)) * (1.0 - smoothstep(every * 0.15, every * 0.6, blur));
}

vec3 boards(vec2 at, vec3 wood, float wide, float long, out float rough) {
	float row = floor(at.y / wide);
	float along = at.x + dice(vec2(row, 3.0)) * long;
	float board = floor(along / long);
	float tint = dice(vec2(board, row));
	vec2 grain_at = at + vec2(tint * 77.0, 0.0);
	float grain = texture(specks, grain_at * vec2(0.006, 0.12)).r;
	float fine = texture(specks, grain_at * vec2(0.02, 0.6)).r;
	vec3 color = wood * (0.74 + 0.22 * tint + 0.26 * grain + 0.12 * fine);
	color *= 1.0 - 0.5 * max(line_at(at.y, wide, 0.14), line_at(along, long, 0.14));
	rough = 0.34 + 0.3 * grain;
	return color;
}

vec3 rug(vec2 at, vec2 half_size) {
	vec2 inside = half_size - abs(at);
	float edge = min(inside.x, inside.y);
	vec3 red = vec3(0.42, 0.075, 0.06);
	vec3 navy = vec3(0.045, 0.075, 0.16);
	vec3 cream = vec3(0.72, 0.6, 0.42);
	vec3 color = red;
	// Diamonds in the middle.
	vec2 cell = vec2(16.0, 16.0);
	vec2 q = abs(fract(at / cell + 0.5) - 0.5) * 2.0;
	float diamond = q.x + q.y;
	color = mix(color, navy, step(diamond, 0.62));
	color = mix(color, cream, step(diamond, 0.4) - step(diamond, 0.3));
	color = mix(color, vec3(0.62, 0.32, 0.1), step(diamond, 0.16));
	float big = abs(at.x) / half_size.x + abs(at.y) / half_size.y;
	color = mix(color, cream, step(abs(big - 0.72), 0.018));
	// The border.
	color = mix(color, cream, step(edge, 12.5));
	color = mix(color, navy, step(edge, 11.5));
	float bead = length(fract(at / 4.0 + 0.5) - 0.5);
	color = mix(color, vec3(0.66, 0.36, 0.12), step(bead, 0.24) * step(edge, 9.5) * step(4.5, edge));
	color = mix(color, cream, step(edge, 3.2));
	color = mix(color, red, step(edge, 2.2));
	float pile = texture(specks, at * vec2(0.35, 0.08)).r * 0.5 + texture(specks, at * 0.55).r * 0.5;
	return color * (0.62 + 0.62 * pile);
}

vec3 round_rug(vec2 at, float size) {
	float out_there = length(at);
	float angle = atan(at.y, at.x);
	vec3 color = vec3(0.86, 0.72, 0.42);
	color = mix(color, vec3(0.78, 0.26, 0.16), step(size * 0.3, out_there));
	color = mix(color, vec3(0.88, 0.8, 0.66), step(size * 0.52, out_there));
	// Sun rays.
	float ray = step(0.0, sin(angle * 16.0));
	color = mix(color, vec3(0.86, 0.5, 0.18), ray * step(size * 0.3, out_there) * step(out_there, size * 0.52));
	color = mix(color, vec3(0.14, 0.36, 0.44), step(size * 0.7, out_there));
	color = mix(color, vec3(0.88, 0.8, 0.66), step(size * 0.93, out_there));
	return color * (0.66 + 0.55 * texture(specks, at * 0.4).r);
}

vec3 floor_color(vec2 at, out float rough) {
	vec3 color;
	if (at.y > 6.0) {
		if (at.x < 20.0) {
			color = boards(at, vec3(0.6, 0.36, 0.175), 4.2, 46.0, rough);
			vec2 on_rug = at - vec2(-114.0, 143.0);
			vec2 half_size = vec2(66.0, 45.0);
			vec2 off = abs(on_rug) - half_size;
			if (max(off.x, off.y) < 0.0) {
				color = rug(on_rug, half_size);
				rough = 0.95;
			} else if (off.x > 0.0 && off.x < 2.6 && off.y < 0.0) {
				float strand = step(0.45, fract(at.y * 1.6));
				color = mix(color, vec3(0.74, 0.64, 0.48), strand);
				rough = 0.9;
			}
		} else {
			vec2 tile = floor(at / 10.2);
			float is_dark = mod(tile.x + tile.y, 2.0);
			float speck = texture(specks, at * 0.05).r;
			color = mix(vec3(0.76, 0.69, 0.55), vec3(0.52, 0.2, 0.11), is_dark) * (0.84 + 0.12 * dice(tile) + 0.16 * speck);
			color = mix(color, vec3(0.42, 0.38, 0.33), max(line_at(at.x, 10.2, 0.3), line_at(at.y, 10.2, 0.3)));
			rough = 0.28 + 0.25 * speck;
		}
	} else if (at.x < 48.0) {
		color = boards(at.yx, vec3(0.66, 0.52, 0.38), 5.2, 52.0, rough);
		vec2 on_rug = at - vec2(-88.0, -64.0);
		if (length(on_rug) < 42.0) {
			color = round_rug(on_rug, 42.0);
			rough = 0.95;
		}
		// Nobody ever sweeps under the bed.
		vec2 off = max(abs(at - vec2(-96.0, -174.0)) - vec2(30.0, 34.0), 0.0);
		float dust = 1.0 - smoothstep(0.0, 9.0, length(off));
		dust *= 0.35 + 0.65 * texture(specks, at * 0.03).r;
		color = mix(color, vec3(0.42, 0.4, 0.38), dust * 0.75);
		rough = mix(rough, 1.0, dust);
	} else {
		vec2 turned = vec2(at.x + at.y, at.x - at.y) * 0.7071;
		vec2 tile = floor(turned / 7.0);
		float is_dark = mod(tile.x + tile.y, 2.0);
		float speck = texture(specks, at * 0.06).r;
		color = mix(vec3(0.78, 0.8, 0.77), vec3(0.24, 0.45, 0.47), is_dark) * (0.86 + 0.1 * dice(tile) + 0.12 * speck);
		color = mix(color, vec3(0.5, 0.52, 0.5), max(line_at(turned.x, 7.0, 0.22), line_at(turned.y, 7.0, 0.22)));
		rough = 0.22 + 0.25 * speck;
	}
	return color;
}
