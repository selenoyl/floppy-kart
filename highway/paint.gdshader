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
varying vec3 to_eye;

const float HEADLIGHT = 1.0;
const float TAIL_LIGHT = 2.0;
const float WINDOW = 3.0;
const float SIGN = 4.0;
const float SIGN_BACK = 5.0;

void vertex() {
	own = INSTANCE_CUSTOM;
	part = floor(UV.x + 0.5);
	to_eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX;
}

// How far along the ray it meets something round, or -1.
float meet(vec3 from, vec3 ray, vec3 size) {
	from /= size;
	ray /= size;
	float a = dot(ray, ray);
	float b = dot(from, ray);
	float inside = b * b - a * (dot(from, from) - 1.0);
	return inside < 0.0 ? -1.0 : (-b - sqrt(inside)) / a;
}

// Whoever is behind the glass, seen through it. Lengths are in heads.
vec3 driver(vec3 from, vec3 ray, vec3 glass) {
	// Asleep, with the head on the steering wheel.
	vec3 head = from - vec3(0.15, -1.25, -1.1) * asleep;
	float far = meet(head, ray, vec3(1.0, 1.12, 1.0));
	if (far > 0.0) {
		vec3 at = head + ray * far;
		bool is_eye = at.z < 0.0 && length(vec2(abs(at.x) - 0.4, at.y - 0.18)) < 0.18;
		return is_eye ? vec3(0.01) : vec3(0.72, 0.47, 0.05) * (0.7 + 0.3 * at.y);
	}
	vec3 chest = from - vec3(0.0, -2.75, 0.3);
	far = meet(chest, ray, vec3(1.75, 1.75, 0.95));
	if (far > 0.0) {
		return vec3(0.1, 0.17, 0.26) * (0.75 + 0.25 * (chest + ray * far).y);
	}
	return glass;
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
	ROUGHNESS = UV.y;
	if (part == WINDOW) {
		color = driver(vec3(UV2, UV.y), -normalize(to_eye), color);
		ROUGHNESS = 0.3;
	}
	ALBEDO = color;
	SPECULAR = part == WINDOW ? 0.2 : 0.5;
	if (part == HEADLIGHT) {
		EMISSION = color * 2.2;
	} else if (part == TAIL_LIGHT) {
		EMISSION = color * 1.1;
	}
}
