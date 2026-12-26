shader_type spatial;
// Diner floor tiles, scuffed.

uniform vec3 light : source_color = vec3(0.86, 0.8, 0.68);
uniform vec3 dark : source_color = vec3(0.42, 0.1, 0.09);
uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world.xz / 1.1;
	vec2 cell = floor(at);
	vec2 edge = abs(fract(at) - 0.5);
	float gap = smoothstep(0.485, 0.495, max(edge.x, edge.y));
	float wear = texture(specks, at * 0.012).r * 0.6 + texture(specks, at * 0.045).r * 0.4;
	vec3 color = mix(dark, light, mod(cell.x + cell.y, 2.0));
	color *= 0.78 + 0.35 * wear;
	ALBEDO = mix(color, vec3(0.12, 0.1, 0.09), gap * 0.7);
	ROUGHNESS = 0.35 + 0.4 * wear;
}
