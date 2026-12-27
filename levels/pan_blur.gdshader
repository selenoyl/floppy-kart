shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Smears the picture a little along the way the view turns.

uniform sampler2D picture : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 smear = vec2(0.0);

void fragment() {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		sum += texture(picture, SCREEN_UV + smear * (float(i) / 5.0 - 0.5)).rgb;
	}
	COLOR = vec4(sum / 6.0, 1.0);
}
