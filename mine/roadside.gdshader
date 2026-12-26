shader_type spatial;
render_mode specular_disabled;
// Boards beside the road, lit by the same lamps.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
uniform vec3 wood : source_color = vec3(0.5, 0.35, 0.22);
uniform float plank_length = 4.0;
uniform float power = 1.0;
uniform float lamp_from = 6.0;
uniform float lamp_gap = 27.0;

void fragment() {
	vec2 at = vec2(UV.y, UV.x * 1.4);
	float plank = floor(at.x / plank_length);
	float luck = fract(sin(plank * 12.99) * 43758.5);
	float grain = texture(specks, at * vec2(0.012, 0.35) + luck).r;
	float join = abs(fract(at.x / plank_length) - 0.5) * plank_length;
	vec3 color = wood * (0.65 + 0.4 * grain + 0.25 * luck) * (1.0 - 0.6 * smoothstep(plank_length * 0.5 - 0.09, plank_length * 0.5 - 0.03, join));
	float away = abs(fract((UV.y - lamp_from) / lamp_gap + 0.5) - 0.5) * lamp_gap;
	ALBEDO = color;
	EMISSION = color * exp(-away * away / 60.0) * power * vec3(0.95, 0.6, 0.28);
	ROUGHNESS = 0.95;
}
