shader_type spatial;
// The walls of the Stunt Bowl: broad slanted stripes under a pale edge.

uniform vec3 first : source_color = vec3(0.02, 0.5, 0.55);
uniform vec3 second : source_color = vec3(0.03, 0.62, 0.64);
uniform vec3 edge : source_color = vec3(1.0, 0.93, 0.8);
uniform float top = 7.44;

void fragment() {
	float wave = (UV.x + UV.y * 0.9) / 11.0;
	float soft = fwidth(wave) + 0.002;
	float saw = fract(wave);
	float stripe = smoothstep(0.0, soft, saw) - smoothstep(0.5, 0.5 + soft, saw);
	vec3 color = mix(first, second, stripe);
	float blur = max(fwidth(UV.y), 0.01);
	color = mix(color, edge, smoothstep(top - 0.5 - blur, top - 0.5 + blur, UV.y));
	color = mix(color, edge, 1.0 - smoothstep(0.05, 0.05 + blur, UV.y));
	ALBEDO = color;
	ROUGHNESS = 0.7;
}
