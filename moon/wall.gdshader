shader_type spatial;
// White panels with an orange edge on top. UV.y is how far along the road it
// is, in meters.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 at;
varying float high;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	high = NORMAL.y;
}

void fragment() {
	float fine = texture(noise, vec2(UV.y * 0.09, at.y * 0.2)).r;
	vec3 color = mix(vec3(0.72, 0.74, 0.79), vec3(0.86, 0.87, 0.9), fine);
	float seam = abs(fract(UV.y / 3.0) - 0.5) * 3.0;
	color *= 1.0 - 0.45 * smoothstep(0.07, 0.03, seam);
	color = mix(color, vec3(0.98, 0.5, 0.12), step(0.6, high));
	ALBEDO = pow(color, vec3(2.2));
	ROUGHNESS = 0.6;
}
