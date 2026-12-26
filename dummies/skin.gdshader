shader_type spatial;
// A whole body part in one go: paint, face, clothes, and the marks of a crash
// test dummy. COLOR.a says what mark there is: 1 is none, half is the
// checkerboard on the chest and the back, and 0 is the plus on the ears. UV is
// where on that mark, which reaches from -1 to 1. Without a mark, UV.x is how
// metallic it is.
//
// UV2.x is how rough it is. UV2.y is how much nearer to the camera cloth is drawn,
// so that a belt or hips swinging underneath never poke through.

const vec3 BLACK = vec3(0.12, 0.12, 0.13);
const vec3 WHITE = vec3(0.95);
// Half the length and half the width of each stroke of the plus.
const vec2 STROKE = vec2(0.62, 0.18);
varying vec3 paint;

float box(vec2 p, vec2 size, float soft) {
	vec2 past = abs(p) - size;
	return 1.0 - smoothstep(-soft, soft, max(past.x, past.y));
}

void vertex() {
	paint = COLOR.rgb;
	vec4 place = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * place;
	if (UV2.y > 0.0) {
		vec4 nearer = PROJECTION_MATRIX * vec4(place.xyz - normalize(place.xyz) * UV2.y, 1.0);
		POSITION.z = nearer.z / nearer.w * POSITION.w;
	}
}

void fragment() {
	vec2 soft = fwidth(UV) * 0.7 + 0.005;
	if (COLOR.a > 0.75) {
		ALBEDO = paint;
		METALLIC = UV.x;
	} else if (COLOR.a > 0.25) {
		vec2 inside = 1.0 - smoothstep(1.0 - soft, 1.0 + soft, abs(UV));
		vec2 side = smoothstep(-soft, soft, UV);
		float is_light = mix(side.y, 1.0 - side.y, 1.0 - side.x);
		ALBEDO = mix(paint, mix(BLACK, WHITE, is_light), inside.x * inside.y);
	} else {
		float edge = max(soft.x, soft.y);
		float inside = 1.0 - smoothstep(1.0 - edge, 1.0 + edge, length(UV));
		float plus = max(box(UV, STROKE, edge), box(UV, STROKE.yx, edge));
		ALBEDO = mix(BLACK, WHITE, inside * (1.0 - plus));
	}
	ROUGHNESS = UV2.x;
}
