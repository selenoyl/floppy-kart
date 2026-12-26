shader_type sky;
// Stars, a dusty nebula and one big planet, all round and under the road too.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
uniform vec3 planet_at = vec3(0.86, 0.13, 0.5);
uniform float planet_size = 0.42;
uniform vec3 sun_way = vec3(0.4, 0.5, 0.75);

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
	vec2 at = way.xz / (1.0 + abs(way.y));
	float broad = texture(specks, at * 0.011 + 0.2).r * 0.6 + texture(specks, at * 0.031).r * 0.4;
	float fine = texture(specks, at * 0.09).r;
	float band = 1.0 - smoothstep(0.0, 0.75, abs(dot(way, normalize(vec3(0.35, 0.8, -0.45))) + 0.08));
	float cloud = smoothstep(0.38, 0.72, broad * 0.8 + fine * 0.2 + band * 0.16) * (0.25 + 0.75 * band);
	vec3 dust = mix(vec3(0.34, 0.13, 0.17), vec3(0.09, 0.22, 0.27), smoothstep(0.4, 0.6, texture(specks, at * 0.017 + 0.6).r));
	vec3 color = vec3(0.012, 0.015, 0.032) + dust * cloud * cloud * 1.5 + vec3(0.03, 0.035, 0.06) * broad;
	color += vec3(0.95, 0.95, 1.0) * stars(way, 70.0, 0.05) * 1.1;
	color += vec3(1.0, 0.86, 0.7) * stars(way.zxy, 34.0, 0.022) * 1.5;
	// A ball seen from outside, worked out from how far off its middle we look.
	vec3 middle = normalize(planet_at);
	vec3 off = way - middle * dot(way, middle);
	float share = length(off) / planet_size;
	if (dot(way, middle) > 0.0 && share < 1.12) {
		float rim = sqrt(max(1.0 - share * share, 0.0));
		vec3 out_ = off / planet_size - middle * rim;
		float light = smoothstep(-0.12, 0.75, dot(out_, normalize(sun_way)));
		vec3 pole = normalize(vec3(0.25, 1.0, 0.1));
		float height = dot(out_, pole);
		float swirl = texture(specks, vec2(height * 0.05, atan(out_.x, -out_.z) * 0.012)).r;
		float bands = texture(specks, vec2(height * 0.16 + swirl * 0.03, 0.31)).r;
		vec3 ground = mix(vec3(0.36, 0.2, 0.16), vec3(0.72, 0.55, 0.4), smoothstep(0.3, 0.7, bands));
		ground = mix(ground, vec3(0.32, 0.4, 0.42), smoothstep(0.6, 0.95, abs(height)));
		vec3 planet = ground * light * 0.9 + vec3(0.02, 0.02, 0.035);
		planet += vec3(0.5, 0.45, 0.4) * pow(1.0 - rim, 4.0) * light;
		color = mix(color, planet, smoothstep(1.002, 0.994, share));
		color += vec3(0.42, 0.34, 0.3) * smoothstep(1.12, 1.0, share) * step(1.0, share) * 0.4 * smoothstep(-0.5, 0.6, dot(normalize(off), normalize(sun_way)));
	}
	if (LIGHT0_ENABLED) {
		float sun = dot(way, LIGHT0_DIRECTION);
		color += vec3(1.0, 0.95, 0.85) * (smoothstep(0.9992, 0.9995, sun) * 3.0 + pow(max(sun, 0.0), 220.0) * 0.5);
	}
	COLOR = color;
}
