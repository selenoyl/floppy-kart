shader_type spatial;
render_mode cull_disabled;
// See-through near the beach, deep blue further out, with foam where it meets
// the sand. Knows how high the ground is, see BayGround.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D depths : filter_linear, repeat_disable;
uniform vec2 from;
uniform vec2 size;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float ripple = texture(noise, at.xz * 0.03 + vec2(TIME * 0.012, TIME * 0.007)).r;
	float cross_ripple = texture(noise, at.xz * 0.021 - vec2(TIME * 0.009, TIME * 0.013)).r;
	vec2 place = (at.xz - from) / size;
	// 0 at the bottom of the picture is five meters down, 1 is dry.
	float ground = mix(-5.0, 1.0, texture(depths, clamp(place, 0.0, 1.0)).r);
	vec2 past = max(max(-place, place - 1.0), 0.0);
	float deep = clamp(smoothstep(-0.8, -4.6, ground) + length(past * size) * 0.02, 0.0, 1.0);
	vec3 color = mix(vec3(0.26, 0.85, 0.78), vec3(0.05, 0.42, 0.68), deep);
	color += smoothstep(0.56, 0.72, ripple * 0.5 + cross_ripple * 0.5) * 0.16;
	float near = ground + (ripple - 0.5) * 0.35 + sin(TIME * 0.8 + at.x * 0.05) * 0.06;
	float foam = smoothstep(-0.42, -0.2, near);
	float roll = fract(near * 1.3 - TIME * 0.14);
	foam = max(foam, smoothstep(0.86, 0.95, roll) * smoothstep(1.0, 0.97, roll) * smoothstep(-2.4, -0.8, near) * smoothstep(0.35, 0.6, cross_ripple));
	ALBEDO = pow(mix(color, vec3(1.0), clamp(foam, 0.0, 0.92)), vec3(2.2));
	ALPHA = mix(0.55, 0.98, clamp(deep * 1.8 + foam, 0.0, 1.0));
	ROUGHNESS = 0.16;
	SPECULAR = 0.45;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((ripple - 0.5) * 0.35, 0.0, (cross_ripple - 0.5) * 0.35, 0.0)).xyz);
}
