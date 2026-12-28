shader_type spatial;
// Cheese all the way through: the holes are balls cut out of it, so on every
// side they come out round.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float size = 6.0;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float luck(vec3 cell) {
	return fract(sin(dot(cell, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void fragment() {
	vec2 flat_ = abs(facing.y) > 0.6 ? at.xz : (abs(facing.x) > abs(facing.z) ? at.zy : at.xy);
	vec3 color = mix(vec3(0.96, 0.67, 0.13), vec3(1.0, 0.79, 0.29), texture(noise, flat_ * 0.045).r);
	color *= 0.94 + 0.1 * texture(noise, flat_ * 0.4).r;
	vec3 spot = at / size;
	float blur = length(fwidth(spot));
	float hole = 0.0;
	float shade = 0.0;
	for (int i = 0; i < 8; i++) {
		vec3 cell = floor(spot - 0.5) + vec3(float(i & 1), float((i >> 1) & 1), float(i >> 2));
		float dice = luck(cell);
		vec3 middle = cell + 0.5 + (vec3(dice, fract(dice * 57.3), fract(dice * 91.7)) - 0.5) * 0.4;
		float wide = 0.16 + 0.2 * fract(dice * 33.1);
		vec3 off = spot - middle;
		float away = length(off) / wide;
		float soft = max(blur / wide, 0.03);
		float inside = (1.0 - smoothstep(1.0 - soft, 1.0 + soft, away)) * step(0.3, dice);
		if (inside > hole) {
			hole = inside;
			// Dark under its upper edge, and lit at the bottom.
			shade = clamp(0.5 + 0.55 * off.y / wide, 0.0, 1.0);
		}
	}
	color = mix(color, mix(vec3(0.95, 0.68, 0.2), vec3(0.8, 0.52, 0.1), shade), hole);
	ALBEDO = pow(color, vec3(2.2));
	// Light goes a little way into it.
	EMISSION = pow(color, vec3(2.2)) * 0.6;
	ROUGHNESS = 0.7;
	SPECULAR = 0.25;
}
