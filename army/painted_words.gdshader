shader_type spatial;
// Words painted along both sides of something round, such as an airplane. This
// goes on a slightly bigger copy of it, and only the letters show.

uniform sampler2D words : filter_linear_mipmap, repeat_disable;
uniform vec3 paint : source_color = vec3(0.95, 0.93, 0.84);
uniform float radius = 1.0;
// How long and how high the words are, and how far along and up they start.
uniform vec2 size = vec2(1.0, 1.0);
uniform vec2 middle = vec2(0.0, 0.0);
varying vec3 skin;

void vertex() {
	skin = VERTEX;
}

void fragment() {
	// The thing lies on its side, so its y goes backward and its -z goes up.
	float side = sign(skin.x);
	float along = -(skin.y - middle.x) * side;
	float up = atan(-skin.z, abs(skin.x)) * radius - middle.y;
	vec2 at = vec2(along, -up) / size + 0.5;
	if (any(lessThan(at, vec2(0.0))) || any(greaterThan(at, vec2(1.0)))) {
		discard;
	}
	ALPHA = texture(words, at).r;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALBEDO = paint;
	ROUGHNESS = 0.6;
}
