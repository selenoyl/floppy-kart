shader_type canvas_item;
// The scenery behind the level select. The next place wobbles in through a
// blob that grows from the middle, and then takes a moment to stop shaking.

uniform sampler2D from_place : filter_linear_mipmap, source_color;
uniform sampler2D to_place : filter_linear_mipmap, source_color;
uniform bool from_nothing = false;
uniform bool to_nothing = false;
// How far along the change is, and seconds since it began.
uniform float share = 1.0;
uniform float since = 9.0;
uniform float age = 0.0;
uniform vec2 drift = vec2(0.0);
uniform float shape = 1.7778;
uniform vec4 rim : source_color = vec4(1.0, 0.96, 0.86, 1.0);

const float PICTURE = 16.0 / 9.0;

vec3 place(sampler2D picture, vec2 uv, float shake) {
	vec2 at = uv - 0.5;
	at *= shape > PICTURE ? vec2(1.0, PICTURE / shape) : vec2(shape / PICTURE, 1.0);
	// Jelly.
	at += vec2(sin(at.y * 9.0 + since * 17.0), cos(at.x * 7.0 + since * 14.0)) * 0.035 * shake;
	at *= 0.94 - 0.1 * shake * cos(since * 15.0);
	return textureLod(picture, at + 0.5 + drift, 1.3).rgb;
}

void fragment() {
	vec2 at = (UV - vec2(0.5, 0.42)) * vec2(shape, 1.0);
	float around = atan(at.y, at.x);
	float wobble = 0.11 * sin(around * 5.0 + since * 7.0) + 0.06 * sin(around * 8.0 - since * 11.0) + 0.035 * sin(around * 13.0 + since * 9.0);
	float edge = share * (length(vec2(shape, 1.0)) * 0.5 + 0.35);
	float inside = edge * (1.0 + wobble) - length(at);
	float soft = fwidth(length(at)) * 1.5;
	float width = 0.035 * smoothstep(0.0, 0.15, share);
	float is_new = share >= 1.0 ? 1.0 : smoothstep(-soft, soft, inside - width);
	float is_rim = share >= 1.0 || share <= 0.0 ? 0.0 : smoothstep(-soft, soft, inside) - is_new;
	vec4 before = from_nothing ? vec4(0.0) : vec4(place(from_place, UV, 0.0), 1.0);
	vec4 after = to_nothing ? vec4(0.0) : vec4(place(to_place, UV, exp(-since * 3.6)), 1.0);
	vec4 color = mix(before, after, is_new);
	color = mix(color, rim, is_rim);
	// Darker at the top and bottom, where the words are.
	float shade = 0.42 * smoothstep(0.42, 1.0, UV.y) + 0.28 * smoothstep(0.35, 0.0, UV.y);
	color.rgb *= 1.0 - shade * (1.0 - is_rim);
	COLOR = color;
}
