shader_type spatial;
// Gray dust, with small craters painted into it wherever it is flat enough.
// The verges of the road use it too, so only the place counts.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 sun = vec3(0.6, 0.5, 0.6);

varying vec3 at;
varying vec3 up;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

vec2 luck(vec2 cell) {
	return fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
}

// Lighter on the side of the rim that faces the sun, darker inside.
float craters(vec2 spot, float size) {
	vec2 cell = floor(spot / size);
	vec2 dice = luck(cell);
	float wide = size * (0.12 + 0.2 * dice.x);
	vec2 off = spot - (cell + 0.5 + (dice - 0.5) * 0.3) * size;
	float away = length(off) / wide;
	float soft = max(length(fwidth(spot)) / wide, 0.02);
	float lit = dot(off / (wide + 0.001), normalize(sun.xz));
	float inside = 1.0 - smoothstep(0.8 - soft, 1.0 + soft, away);
	float rim = smoothstep(0.75, 1.0, away) * (1.0 - smoothstep(1.0, 1.4 + soft, away));
	return (inside * (-0.2 - 0.32 * lit) + rim * 0.26 * lit) * step(0.45, dice.y);
}

void fragment() {
	float big = texture(noise, at.xz * 0.006).r;
	float small = texture(noise, at.xz * 0.06).r;
	float fine = texture(noise, at.xz * 0.5).r;
	vec3 dust = mix(vec3(0.57, 0.57, 0.6), vec3(0.72, 0.71, 0.7), smoothstep(0.3, 0.7, big * 0.65 + small * 0.35));
	dust *= 0.88 + 0.2 * fine;
	float flat_ = smoothstep(0.86, 0.95, up.y);
	dust *= 1.0 + (craters(at.xz, 9.0) + craters(at.xz + 31.0, 3.7) * 0.8) * flat_;
	vec3 rock = mix(vec3(0.36, 0.36, 0.39), vec3(0.54, 0.53, 0.53), fine * 0.6 + small * 0.4);
	vec3 color = mix(rock, dust, smoothstep(0.68, 0.84, up.y + (small - 0.5) * 0.1));
	ALBEDO = pow(color, vec3(2.2));
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
}
