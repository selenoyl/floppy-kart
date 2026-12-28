shader_type spatial;
// A fence of bamboo canes tied together with rope, and black stone on the
// volcano. UV.y is how far along the road it is, in meters, and UV.x goes
// round it.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 rock = vec2(700.0, 960.0);

varying float height;
varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = NORMAL;
}

void fragment() {
	float fine = texture(noise, at.xz * 0.4 + at.y * 0.3).r;
	float cane = fract(UV.y / 0.32);
	float luck = fract(sin(floor(UV.y / 0.32) * 12.99) * 43758.5);
	vec3 color = mix(vec3(0.83, 0.66, 0.34), vec3(0.94, 0.8, 0.47), luck) * (0.88 + 0.2 * fine);
	color *= 0.62 + 0.38 * sin(cane * PI);
	bool is_top = abs(facing.y) > 0.6;
	color *= is_top ? 1.0 : 1.0 - 0.3 * smoothstep(0.05, 0.02, abs(fract(at.y * 1.7 + luck) - 0.5));
	vec3 stone = mix(vec3(0.2, 0.18, 0.19), vec3(0.36, 0.32, 0.31), texture(noise, at.xz * 0.12 + at.y * 0.2).r) * (0.8 + 0.4 * fine);
	color = mix(color, stone, step(rock.x, UV.y) * step(UV.y, rock.y));
	ALBEDO = pow(color, vec3(2.2));
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
}
