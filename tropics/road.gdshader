shader_type spatial;
// What the road is made of changes along the way: pale concrete by the beach,
// planks on the pier, dirt in the jungle, black rock on the volcano. UV.y is
// how far along the road it is, in meters. Also paints the kerbs.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 pier;
uniform float jungle_to = 700.0;
uniform float rock_to = 960.0;
uniform float dirt_to = 1235.0;
uniform float width = 15.0;
// Stripes for the kerbs instead.
uniform bool is_kerb = false;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float between(float a, float b, float y, float ease) {
	return smoothstep(a - ease, a + ease, y) * (1.0 - smoothstep(b - ease, b + ease, y));
}

void fragment() {
	float along = UV.y;
	float side = (UV.x - 0.5) * width;
	float small = texture(noise, at.xz * 0.028).r;
	float fine = texture(noise, at.xz * 0.5).r;
	float big = texture(noise, at.xz * 0.013).r;
	float edge = (small - 0.5) * 14.0;
	vec3 color;
	float rough = 0.9;
	if (is_kerb) {
		color = mix(vec3(0.97, 0.94, 0.88), vec3(0.96, 0.42, 0.36), step(0.5, fract(along / 4.0)));
		color = mix(color, vec3(0.3, 0.26, 0.25), between(jungle_to, rock_to, along, 1.0) * 0.6);
		color *= 0.9 + 0.14 * fine;
	} else {
		// Concrete slabs, bleached by the sun, with sand blown over them.
		color = mix(vec3(0.77, 0.73, 0.66), vec3(0.86, 0.82, 0.74), small) * (0.94 + 0.1 * fine);
		float seam = min(abs(fract(along / 6.0) - 0.5) * 6.0, abs(abs(side) - 3.75));
		color *= 1.0 - 0.22 * smoothstep(0.07, 0.02, seam);
		float dash = smoothstep(0.16, 0.12, abs(side)) * step(0.5, fract(along / 8.0));
		color = mix(color, vec3(0.16, 0.66, 0.66), dash * 0.85);
		color = mix(color, vec3(0.95, 0.84, 0.6), smoothstep(0.5, 0.75, big * 0.55 + small * 0.45 + abs(side) * 0.02) * 0.75);
		// Packed dirt with two worn tracks.
		vec3 dirt = mix(vec3(0.5, 0.32, 0.19), vec3(0.65, 0.44, 0.27), small) * (0.88 + 0.22 * fine);
		dirt *= 1.0 - 0.14 * smoothstep(1.1, 0.2, abs(abs(side) - 3.2));
		color = mix(color, dirt, between(pier.y, dirt_to, along + edge * 0.6, 7.0));
		// Cooled lava, still glowing in some of the cracks.
		vec3 rock = mix(vec3(0.17, 0.15, 0.16), vec3(0.29, 0.26, 0.26), small) * (0.85 + 0.3 * fine);
		float crack = abs(texture(noise, at.xz * 0.035 + 0.4).r - 0.5);
		rock *= 1.0 - 0.4 * smoothstep(0.02, 0.004, crack);
		float on_rock = between(jungle_to, rock_to, along + edge, 9.0);
		color = mix(color, rock, on_rock);
		EMISSION = vec3(1.0, 0.24, 0.03) * smoothstep(0.007, 0.0, crack) * smoothstep(0.52, 0.66, big) * on_rock * 1.6;
		if (along > pier.x && along < pier.y) {
			float board = floor(along / 0.7);
			float luck = fract(sin(board * 12.99) * 43758.5);
			float grain = texture(noise, vec2(side * 0.05 + luck * 7.0, along * 0.9)).r;
			color = mix(vec3(0.58, 0.42, 0.27), vec3(0.74, 0.57, 0.38), luck) * (0.8 + 0.35 * grain);
			color *= 1.0 - 0.6 * smoothstep(0.06, 0.02, abs(fract(along / 0.7) - 0.5 + 0.5 * sign(0.5 - fract(along / 0.7))) * 0.7);
			rough = 0.8;
		}
	}
	ALBEDO = pow(color, vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = 0.2;
}
