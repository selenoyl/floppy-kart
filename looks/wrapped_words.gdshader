shader_type spatial;
// Words painted round something round that stands upright, such as a cup or a
// tank. This goes on a slightly bigger copy of it, and only the letters show.

uniform sampler2D words : filter_linear_mipmap, repeat_disable;
uniform vec3 paint : source_color = vec3(0.95, 0.93, 0.84);
uniform float radius = 1.0;
// How wide, measured round it, and how high.
uniform vec2 size = vec2(1.0, 1.0);
// Which way they face, in radians. 0 is along its z. They can be on both sides.
uniform float turn = 0.0;
uniform bool is_on_both_sides = false;
varying vec3 skin;

void vertex() {
	skin = VERTEX;
}

void fragment() {
	float angle = atan(skin.x, skin.z) - turn;
	if (is_on_both_sides) {
		angle -= PI * round(angle / PI);
	} else {
		angle -= TAU * round(angle / TAU);
	}
	vec2 at = vec2(angle * radius, -skin.y) / size + 0.5;
	if (any(lessThan(at, vec2(0.0))) || any(greaterThan(at, vec2(1.0)))) {
		discard;
	}
	ALPHA = texture(words, at).r;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALBEDO = paint;
	ROUGHNESS = 0.6;
}
