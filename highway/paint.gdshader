shader_type spatial;
// Everything with wheels here. The colors sit in the corners of the mesh, so that all cars of a kind are
// one draw. Corners without alpha take the paint of their own car. See VehicleShapes for the parts.

uniform sampler2D words : filter_linear_mipmap, repeat_disable;
uniform float rows = 8.0;
// 1 when the drivers have nodded off.
uniform float asleep = 0.0;

// The paint, then which words are on the side of the trailer.
varying flat vec4 own;
varying flat float part;

const float HEADLIGHT = 1.0;
const float TAIL_LIGHT = 2.0;
const float DRIVER = 3.0;
const float SIGN = 4.0;
const float SIGN_BACK = 5.0;

void vertex() {
	own = INSTANCE_CUSTOM;
	part = floor(UV.x + 0.5);
	if (part == DRIVER) {
		// Head on the steering wheel.
		VERTEX += vec3(0.0, -0.16, -0.05) * asleep;
	}
}

void fragment() {
	vec3 color = mix(own.rgb, COLOR.rgb, step(0.5, COLOR.a));
	if (part >= SIGN) {
		float row = part == SIGN ? own.a : rows - 1.0;
		float ink = texture(words, vec2(UV2.x, (row + clamp(UV2.y, 0.01, 0.99)) / rows)).r;
		// Dark letters on light trailers, and the other way round.
		vec3 letters = dot(own.rgb, vec3(0.3, 0.6, 0.1)) > 0.4 ? vec3(0.1, 0.09, 0.12) : vec3(0.9, 0.87, 0.78);
		color = mix(color, letters, ink);
	}
	ALBEDO = color;
	ROUGHNESS = UV.y;
	SPECULAR = 0.5;
	if (part == HEADLIGHT) {
		EMISSION = color * 2.2;
	} else if (part == TAIL_LIGHT) {
		EMISSION = color * 1.1;
	}
}
