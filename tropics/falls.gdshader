shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Falling water, and the wave that rolls up the beach. UV.y goes down.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float speed = 1.3;
uniform float thin = 0.62;
uniform vec3 deep : source_color = vec3(0.3, 0.75, 0.85);
// Foam this far from the top.
uniform float crest = 0.12;

void fragment() {
	float streak = texture(noise, vec2(UV.x * 0.9, UV.y * 0.11 - TIME * speed * 0.11)).r;
	float spray = texture(noise, vec2(UV.x * 2.3 + 0.4, UV.y * 0.25 - TIME * speed * 0.2)).r;
	float foam = smoothstep(0.5, 0.68, streak * 0.6 + spray * 0.4);
	foam = max(foam, smoothstep(crest, crest * 0.4, UV.y));
	ALBEDO = mix(deep, vec3(1.0), foam);
	ALPHA = mix(thin, 0.95, foam);
	ROUGHNESS = 0.2;
}
