shader_type spatial;
render_mode unshaded, cull_disabled;
// Slow orange stuff with a black crust drifting on it. UV.y is how far it has
// come, in meters.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
instance uniform float dip = 0.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 flow = vec2(UV.x * 0.032, UV.y * 0.0017 - TIME * 0.0024);
	float slow = texture(noise, flow + texture(noise, at.xz * 0.004).r * 0.05).r;
	float quick = texture(noise, flow * 3.1 + vec2(0.3, -TIME * 0.003)).r;
	float heat = slow * 0.62 + quick * 0.38 + abs(dip) * 0.3;
	vec3 color = mix(vec3(0.16, 0.03, 0.02), vec3(1.05, 0.2, 0.02), smoothstep(0.36, 0.47, heat));
	color = mix(color, vec3(1.7, 0.75, 0.12), smoothstep(0.46, 0.62, heat));
	ALBEDO = color * (0.94 + 0.06 * sin(TIME * 1.7));
}
