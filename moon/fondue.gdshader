shader_type spatial;
render_mode cull_disabled;
// Melted cheese that never stops moving, with bubbles coming up.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
instance uniform float dip = 0.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 flow = at.xz * 0.02 + vec2(TIME * 0.006, 0.0);
	float slow = textureLod(noise, flow * 0.4 + textureLod(noise, at.xz * 0.003 - TIME * 0.003, 3.0).r * 0.2, 2.5).r;
	vec3 color = mix(vec3(0.96, 0.6, 0.1), vec3(1.0, 0.86, 0.42), smoothstep(0.35, 0.65, slow + abs(dip) * 0.3));
	vec2 cell = floor(at.xz / 3.4);
	float dice = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
	float age = fract(TIME * (0.25 + 0.2 * dice) + dice * 7.0);
	float away = length(at.xz / 3.4 - cell - 0.5 - (vec2(dice, fract(dice * 57.0)) - 0.5) * 0.4) / (0.06 + 0.2 * age);
	color += vec3(0.3, 0.26, 0.16) * smoothstep(0.25, 0.0, abs(away - 0.9)) * (1.0 - age) * step(0.4, dice);
	ALBEDO = pow(color, vec3(2.2));
	EMISSION = pow(color, vec3(2.2)) * 0.35;
	ROUGHNESS = 0.25;
}
