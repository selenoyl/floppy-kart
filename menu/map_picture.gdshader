shader_type canvas_item;
// A photo with a thick cream border and round corners. Closed ones are dark
// and gray.

uniform vec2 size = vec2(520.0, 302.0);
uniform float corner = 22.0;
uniform float border = 9.0;
uniform vec4 frame : source_color = vec4(1.0, 0.96, 0.86, 1.0);
uniform float closed = 0.0;
uniform float dim = 0.0;

float box(vec2 at, vec2 half_size, float round_by) {
	vec2 q = abs(at) - half_size + round_by;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - round_by;
}

void fragment() {
	vec2 at = (UV - 0.5) * size;
	float outer = box(at, size * 0.5 - 1.0, corner);
	float inner = box(at, size * 0.5 - 1.0 - border, corner - border * 0.7);
	float soft = max(fwidth(at.x), 0.7);
	vec2 inside = (at / (size - 2.0 * border)) + 0.5;
	vec3 photo = texture(TEXTURE, clamp(inside, 0.0, 1.0)).rgb;
	photo = mix(photo, vec3(dot(photo, vec3(0.3, 0.59, 0.11))) * 0.34, closed);
	vec3 color = mix(frame.rgb, photo, 1.0 - smoothstep(-soft, soft, inner));
	COLOR = vec4(color * (1.0 - dim), 1.0 - smoothstep(-soft, soft, outer)) * COLOR.a;
}
