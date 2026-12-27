shader_type spatial;
// Steel deck plates that have had a lot of ore dragged over them, with a worn
// middle line and hazard paint along both edges. Arrows light up where the
// launcher takes over. UV is across, from 0 to 1, and metres along.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
uniform float width = 15.0;
uniform float launch_from = 1e6;
uniform float launch_to = 1e6;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 at = vec2(UV.x * width, UV.y);
	vec2 blur = fwidth(at);
	float near = 1.0 - smoothstep(0.03, 0.3, max(blur.x, blur.y));
	vec2 size = vec2(3.75, 5.0);
	vec2 plate = floor(at / size);
	float broad = texture(specks, at * 0.021).r;
	float fine = texture(specks, at * vec2(0.21, 0.09)).r;
	float scratch = texture(specks, at * vec2(0.6, 0.013)).r;
	vec3 color = mix(vec3(0.2, 0.215, 0.235), vec3(0.3, 0.31, 0.32), broad) * (0.86 + 0.24 * hash(plate + 3.0));
	color *= 0.8 + 0.35 * fine;
	color = mix(color, vec3(0.42, 0.4, 0.38), smoothstep(0.62, 0.8, scratch) * 0.45);
	// Rust creeps in from the joins.
	vec2 edge = (0.5 - abs(fract(at / size) - 0.5)) * size;
	float join = 1.0 - smoothstep(0.03, 0.05 + max(blur.x, blur.y), min(edge.x, edge.y));
	color = mix(color, vec3(0.3, 0.17, 0.1), smoothstep(0.55, 0.75, broad * 0.6 + fine * 0.4) * (1.0 - smoothstep(0.0, 0.9, min(edge.x, edge.y))) * 0.7);
	color *= 1.0 - 0.6 * join * near;
	// A bolt near every corner.
	color *= 1.0 - 0.35 * near * (1.0 - smoothstep(0.05, 0.08, length(edge - 0.28)));
	float across = abs(UV.x - 0.5) * 2.0;
	color *= 1.0 - 0.18 * smoothstep(0.17, 0.0, abs(across - 0.38));
	float wear = smoothstep(0.32, 0.5, fine * 0.7 + broad * 0.3);
	color = mix(color, vec3(0.7, 0.68, 0.62), wear * 0.85 * step(across, 0.02) * step(0.5, fract(UV.y / 9.0)));
	float stripe = step(0.5, fract((at.x + at.y) / 1.8));
	color = mix(color, mix(vec3(0.05), vec3(0.78, 0.55, 0.07), stripe), (0.35 + 0.65 * wear) * step(0.925, across));
	if (UV.y < 2.0) {
		vec2 square = floor(vec2(UV.x * 15.0, UV.y));
		color = mix(vec3(0.05), vec3(0.85), mod(square.x + square.y, 2.0)) * (0.7 + 0.3 * wear);
	}
	if (UV.y > launch_from && UV.y < launch_to) {
		float arrow = step(0.72, fract((UV.y + across * 5.0) / 5.0 - TIME * 3.0));
		float lit = arrow * step(across, 0.62) * step(0.08, across);
		color *= 1.0 - lit;
		EMISSION = vec3(0.15, 0.85, 1.3) * lit;
	}
	ALBEDO = color;
	ROUGHNESS = 0.55 + 0.35 * fine;
	METALLIC = 0.25;
}
