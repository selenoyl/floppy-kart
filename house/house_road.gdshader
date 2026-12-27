shader_type spatial;
// The road is whatever the house has there: floor, books, window sill, worktop. Tape marks the way.

#include "house_light.gdshaderinc"
#include "house_surfaces.gdshaderinc"

// How far along the road each kind ends, and what kind it is.
uniform float ends[16];
uniform int kinds[16];
uniform int count = 1;
uniform float half_width = 7.5;
// 0 for the road, 1 for beside it and 2 for the tape along its edges.
uniform int part = 0;
varying flat int kind;

const float BOOK = 15.0;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	sun_seen = normalize((VIEW_MATRIX * vec4(TO_SUN, 0.0)).xyz);
	kind = kinds[count - 1];
	for (int i = count - 1; i >= 0; i--) {
		if (UV.y < ends[i] - 0.01) {
			kind = kinds[i];
		}
	}
}

vec3 book_covers(float x, float along, out float rough) {
	float book = floor(along / BOOK);
	float at = fract(along / BOOK) * BOOK;
	float pick = dice(vec2(book, 5.0));
	vec3 cover = pick < 0.2 ? vec3(0.5, 0.09, 0.07) : (pick < 0.4 ? vec3(0.06, 0.2, 0.33) : (pick < 0.6 ? vec3(0.1, 0.3, 0.17) : (pick < 0.8 ? vec3(0.66, 0.38, 0.08) : vec3(0.3, 0.13, 0.33))));
	float cloth = texture(specks, vec2(x, along) * 0.45).r;
	vec3 color = cover * (0.75 + 0.45 * cloth);
	vec3 gold = vec3(0.82, 0.62, 0.26);
	float edge = min(at, BOOK - at);
	color = mix(color, gold, step(1.0, edge) * step(edge, 1.25));
	color = mix(color, cover * 0.5, step(edge, 0.55));
	color = mix(color, vec3(0.85, 0.8, 0.68), step(at, 0.4));
	rough = 0.7;
	return color;
}

void fragment() {
	// Metres across. Beside the road that is from one edge of the strip.
	float x = part == 1 ? UV.x * 2.2 : (UV.x - 0.5) * half_width * 2.0;
	float along = UV.y;
	float rough = 0.6;
	vec3 color;
	float dark = 1.0;
	vec2 at = world.xz;
	if (kind == 0) {
		color = floor_color(at, rough);
		dark = floor_shade(world);
	} else if (kind == 1) {
		color = book_covers(x, along, rough);
	} else if (kind == 2) {
		// Gloss paint, on many layers of older gloss paint.
		float brush = texture(specks, vec2(along * 0.01, x * 0.3)).r;
		color = vec3(0.6, 0.58, 0.52) * (0.86 + 0.2 * brush);
		color *= 1.0 - 0.35 * line_at(along, 60.0, 0.12);
		rough = 0.3;
	} else if (kind == 3) {
		float broad = texture(specks, at * 0.02).r;
		float fine = texture(specks, at * 0.22).r;
		color = mix(vec3(0.3, 0.31, 0.31), vec3(0.46, 0.45, 0.42), broad);
		color = mix(color, vec3(0.6, 0.58, 0.54), 0.6 * smoothstep(0.6, 0.72, fine));
		color = mix(color, vec3(0.2, 0.2, 0.21), 0.6 * smoothstep(0.4, 0.28, fine));
		rough = 0.2;
	} else if (kind == 4) {
		float flute = 0.5 + 0.5 * sin(along * 7.0);
		color = vec3(0.56, 0.38, 0.22) * (0.86 + 0.06 * flute + 0.18 * texture(specks, vec2(x, along) * 0.06).r);
		color = mix(color, vec3(0.7, 0.55, 0.34), step(abs(fract(along / 26.0) - 0.5) * 26.0, 1.5));
		rough = 0.9;
	} else if (kind == 5) {
		color = boards(vec2(along, x + 20.0), vec3(0.72, 0.5, 0.27), 5.2, 90.0, rough);
	} else if (kind == 6) {
		color = boards(vec2(along, x + 20.0), vec3(0.34, 0.16, 0.08), 7.2, 120.0, rough);
		rough = 0.22;
	} else if (kind == 7) {
		// Wooden railway track, for much smaller trains.
		float piece = fract(along / 18.0) * 18.0;
		color = vec3(0.78, 0.58, 0.34) * (0.8 + 0.25 * texture(specks, vec2(along * 0.012, x * 0.35 + floor(along / 18.0) * 0.37)).r);
		if (part == 0) {
			float groove = 1.0 - smoothstep(0.5, 0.62, abs(abs(x) - 4.3));
			color *= 1.0 - 0.45 * groove;
		}
		color *= 1.0 - 0.6 * step(piece, 0.16);
		rough = 0.45;
	} else {
		// A chopping board of glued blocks, with knife marks.
		float strip = floor((x + 30.0) / 2.5);
		float block = floor(along / 6.0 + dice(vec2(strip, 1.0)));
		color = mix(vec3(0.46, 0.25, 0.12), vec3(0.74, 0.5, 0.28), dice(vec2(strip, block)));
		color *= 0.82 + 0.25 * texture(specks, vec2(along * 0.02, x * 0.4)).r;
		rough = 0.5;
	}
	if (part == 0) {
		// Dashes of masking tape down the middle.
		float dash = step(abs(x), 0.2) * step(fract(along / 9.0), 0.45);
		float torn = texture(specks, vec2(x * 0.4, along * 0.3)).r;
		color = mix(color, vec3(0.88, 0.86, 0.78) * (0.85 + 0.2 * torn), dash);
		if (along < 2.4) {
			vec2 square = floor(vec2(UV.x * 15.0, along / 0.8));
			color = mix(vec3(0.05), vec3(0.9), mod(square.x + square.y, 2.0));
		}
	} else if (part == 2) {
		float piece = floor(along / 23.0);
		float torn = texture(specks, vec2(UV.x * 0.3, along * 0.2)).r;
		color = vec3(0.05, 0.36, 0.56) * (0.78 + 0.3 * torn + 0.14 * dice(vec2(piece, 2.0)));
		rough = 0.8;
	}
	ALBEDO = color * mix(0.55, 1.0, dark);
	AO = dark;
	ROUGHNESS = rough;
}
