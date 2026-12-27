shader_type spatial;
// The foot of the walls: each half in its team's color, with a pale edge.

uniform vec3 first : source_color;
uniform vec3 second : source_color;
uniform float top = 4.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float blur = max(fwidth(at.z), 0.02);
	vec3 team = mix(second, first, smoothstep(-blur, blur, at.z));
	// Slanted stripes, a little darker.
	float wave = fract((at.z + at.x + at.y * 1.4) / 7.0);
	float soft = fwidth((at.z + at.x + at.y * 1.4) / 7.0) + 0.002;
	float stripe = smoothstep(0.0, soft, wave) - smoothstep(0.5, 0.5 + soft, wave);
	vec3 color = team * mix(0.62, 0.78, stripe);
	color = mix(color, vec3(0.95), smoothstep(top - 0.34, top - 0.28, at.y));
	color = mix(color, vec3(0.95), 1.0 - smoothstep(0.03, 0.05, at.y));
	color = mix(color, vec3(0.95), 1.0 - smoothstep(0.18, 0.18 + blur, abs(at.z)));
	ALBEDO = color;
	ROUGHNESS = 0.65;
}
