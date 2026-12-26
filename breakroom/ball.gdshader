shader_type spatial;
// A pool ball: one color all over, a band of it on white, or the white one.

uniform vec3 color : source_color = vec3(1.0);
// 0 is the white ball, and from 9 they have a stripe.
uniform int number = 0;
uniform sampler2D numbers : filter_linear_mipmap, repeat_disable;

varying vec3 place;

void vertex() {
	place = normalize(VERTEX);
}

void fragment() {
	vec3 cream = vec3(0.92, 0.9, 0.82);
	vec3 paint = color;
	if (number == 0) {
		// Spots, to see it roll.
		vec3 far = abs(place);
		paint = mix(cream, vec3(0.75, 0.06, 0.05), smoothstep(0.978, 0.984, max(far.x, max(far.y, far.z))));
	} else {
		if (number > 8) {
			paint = mix(color, cream, smoothstep(0.52, 0.56, abs(place.y)));
		}
		float middle = smoothstep(0.86, 0.88, abs(place.x));
		vec2 at = vec2(place.z * -sign(place.x), -place.y) / 0.62 + 0.5;
		vec2 in_row = vec2((clamp(at.x, 0.03, 0.97) + float(number - 1)) / 15.0, at.y);
		paint = mix(paint, cream * textureLod(numbers, in_row, 1.0).r, middle);
	}
	ALBEDO = paint;
	ROUGHNESS = 0.14;
}
