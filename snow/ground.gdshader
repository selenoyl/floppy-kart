shader_type spatial;
// Snow over everything, packed and dirty where people drive, black pebbles by the
// water, bare rock where it is steep, and ice on the lake.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 runway;
// The middle of the lake, and half its size.
uniform vec4 lake;

varying vec3 at;
varying vec3 up;

// Smooth patches about one unit wide.
float soft(vec2 place) {
	vec2 cell = floor(place);
	vec2 part = place - cell;
	part = part * part * (3.0 - 2.0 * part);
	return texture(noise, (cell + part + 0.5) / 256.0).r;
}

// The same, but fine enough for thin lines.
float exact(vec2 place) {
	ivec2 cell = ivec2(floor(place));
	vec2 part = fract(place);
	part = part * part * (3.0 - 2.0 * part);
	float top = mix(texelFetch(noise, cell & ivec2(255), 0).r, texelFetch(noise, (cell + ivec2(1, 0)) & ivec2(255), 0).r, part.x);
	float low = mix(texelFetch(noise, (cell + ivec2(0, 1)) & ivec2(255), 0).r, texelFetch(noise, (cell + ivec2(1, 1)) & ivec2(255), 0).r, part.x);
	return mix(top, low, part.y);
}

void vertex() {
	at = VERTEX;
	up = NORMAL;
}

void fragment() {
	float big = soft(at.xz / 11.0) * 0.65 + soft(at.zx / 4.3 + 7.0) * 0.35;
	float small = soft(at.xz / 1.7) * 0.6 + soft(at.zx / 0.7 + 3.0) * 0.4;
	float fine = soft(at.xz / 0.16);
	vec3 snow = mix(vec3(0.8, 0.87, 0.96), vec3(0.95, 0.97, 1.0), smoothstep(0.25, 0.7, big * 0.5 + small * 0.5));
	snow *= 0.97 + 0.05 * fine;
	vec3 pebbles = mix(vec3(0.22, 0.24, 0.28), vec3(0.42, 0.44, 0.48), fine) * mix(0.7, 1.0, smoothstep(0.05, 0.5, at.y));
	vec3 color = mix(pebbles, snow, smoothstep(0.85, 1.05, at.y + (small - 0.5) * 0.9));
	// Two tracks in the road, one for the wheels on either side.
	vec3 packed = mix(vec3(0.56, 0.55, 0.56), vec3(0.72, 0.72, 0.75), small) * (0.9 + 0.2 * fine);
	float worn = max(smoothstep(0.35, 0.65, COLOR.r + (small - 0.5) * 0.6), smoothstep(0.35, 0.7, COLOR.g + (small - 0.5) * 0.7) * 0.7);
	color = mix(color, packed, worn * smoothstep(0.9, 1.4, at.y));
	vec3 rock = mix(vec3(0.3, 0.32, 0.37), vec3(0.47, 0.49, 0.54), fine);
	color = mix(color, rock, (1.0 - smoothstep(0.78, 0.85, up.y + (small - 0.5) * 0.08)) * smoothstep(1.0, 1.6, at.y));
	// The lake, with cracks and some snow that the wind has left.
	float out_by = length((at.xz - lake.xy) / lake.zw);
	float is_ice = (1.0 - smoothstep(0.985, 1.005, out_by + (small - 0.5) * 0.03)) * step(at.y, 0.62);
	float crack = 1.0;
	if (is_ice > 0.0) {
		vec2 bent = at.xz + sin(at.zx * 1.7) * 0.25 + sin(at.zx * 0.6 + 1.0) * 0.5;
		crack = min(abs(exact(bent / 6.5 + 11.0) - 0.5), abs(exact(bent.yx / 10.0) - 0.47));
	}
	vec3 ice = mix(vec3(0.42, 0.66, 0.78), vec3(0.62, 0.82, 0.9), smoothstep(0.3, 0.7, big * 0.6 + small * 0.4));
	ice = mix(ice, vec3(0.9, 0.97, 1.0), (1.0 - smoothstep(0.004, 0.012, crack)) * 0.9);
	ice = mix(ice, snow, smoothstep(0.56, 0.68, big * 0.75 + small * 0.25) * 0.85);
	// Swept for the planes, with a line down the middle and one along each side.
	vec2 strip = abs(at.xz - runway);
	float swept = (1.0 - smoothstep(6.9, 7.3, strip.y)) * (1.0 - smoothstep(55.0, 56.0, strip.x));
	ice = mix(ice, vec3(0.47, 0.7, 0.81) * (0.95 + 0.1 * small), swept * 0.85);
	float line = step(strip.y, 0.3) * step(0.5, fract((at.x - runway.x) / 9.0)) + step(abs(strip.y - 6.4), 0.18);
	ice = mix(ice, vec3(0.93, 0.36, 0.16), line * step(strip.x, 55.0) * 0.85);
	color = mix(color, ice, is_ice);
	ALBEDO = pow(color, vec3(2.2));
	ROUGHNESS = mix(0.95, 0.22, is_ice);
	SPECULAR = mix(0.15, 0.5, is_ice);
}
