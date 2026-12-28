shader_type sky;
// Black, with stars, and the Earth hanging over the horizon.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
uniform vec3 planet_at = vec3(-0.85, 0.3, -0.3);
uniform float planet_size = 0.17;
uniform vec3 sun_way = vec3(0.3, 0.35, 0.8);

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float stars(vec3 way, float scale, float share) {
	vec3 at = way * scale;
	vec3 cell = floor(at);
	float luck = hash(cell);
	float away = length(fract(at) - 0.5 - 0.25 * vec3(fract(luck * 91.0) - 0.5, fract(luck * 57.0) - 0.5, fract(luck * 23.0) - 0.5));
	return step(1.0 - share, luck) * smoothstep(0.24, 0.05, away) * (0.35 + 0.65 * fract(luck * 371.0));
}

void sky() {
	vec3 way = EYEDIR;
	float band = 1.0 - smoothstep(0.0, 0.5, abs(dot(way, normalize(vec3(0.35, 0.6, -0.7)))));
	float cloud = texture(specks, way.xz / (1.0 + abs(way.y)) * 0.05).r;
	vec3 color = vec3(0.004, 0.005, 0.012) + vec3(0.05, 0.05, 0.08) * band * cloud * cloud;
	color += vec3(0.95, 0.95, 1.0) * stars(way, 70.0, 0.05) * 1.1;
	color += vec3(1.0, 0.88, 0.75) * stars(way.zxy, 34.0, 0.022) * 1.5;
	// A ball seen from outside, worked out from how far off its middle we look.
	vec3 middle = normalize(planet_at);
	vec3 off = way - middle * dot(way, middle);
	float share = length(off) / planet_size;
	if (dot(way, middle) > 0.0 && share < 1.25) {
		float rim = sqrt(max(1.0 - share * share, 0.0));
		vec3 out_ = off / planet_size - middle * rim;
		float light = smoothstep(-0.1, 0.6, dot(out_, normalize(sun_way)));
		vec2 on = vec2(atan(out_.x, -out_.z) * 0.16 + TIME * 0.0002, out_.y * 0.26);
		float land = textureLod(specks, on * 0.16 + 0.13, 3.0).r * 0.7 + textureLod(specks, on * 0.5, 2.5).r * 0.3;
		vec3 earth = mix(vec3(0.02, 0.12, 0.42), vec3(0.03, 0.25, 0.55), smoothstep(0.3, 0.5, land));
		vec3 green = mix(vec3(0.07, 0.27, 0.07), vec3(0.42, 0.34, 0.16), smoothstep(0.55, 0.68, land));
		earth = mix(earth, green, smoothstep(0.515, 0.535, land));
		earth = mix(earth, vec3(0.9, 0.93, 0.95), smoothstep(0.86, 0.93, abs(out_.y)));
		float white = textureLod(specks, on * vec2(0.4, 0.26) + vec2(TIME * 0.0002, 0.4), 3.5).r * 0.7 + textureLod(specks, on * vec2(1.0, 0.62), 3.0).r * 0.3;
		earth = mix(earth, vec3(0.95), smoothstep(0.5, 0.66, white) * 0.85);
		earth = earth * (0.015 + 1.1 * light) + vec3(0.2, 0.45, 0.9) * pow(1.0 - rim, 3.0) * light;
		color = mix(color, earth, smoothstep(1.004, 0.99, share));
		color += vec3(0.2, 0.45, 1.0) * smoothstep(1.22, 1.0, share) * step(1.0, share) * 0.45 * smoothstep(-0.4, 0.6, dot(normalize(off), normalize(sun_way)));
	}
	if (LIGHT0_ENABLED) {
		float sun = dot(way, LIGHT0_DIRECTION);
		color += vec3(1.0, 0.97, 0.9) * (smoothstep(0.9989, 0.9993, sun) * 4.0 + pow(max(sun, 0.0), 260.0) * 0.6);
	}
	COLOR = color;
}
