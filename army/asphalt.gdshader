shader_type spatial;
// An old army road: patched, dusty, with a dashed line down the middle.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;

void fragment() {
	// UV is across from 0 to 1, and metres along.
	vec2 at = vec2(UV.x * 15.0, UV.y);
	float broad = texture(specks, at * vec2(0.03, 0.012)).r;
	float fine = texture(specks, at * 0.17).r;
	vec3 color = vec3(0.15, 0.15, 0.145) * (0.8 + 0.25 * broad + 0.25 * fine);
	// Repairs, a bit darker, each a neat square that somebody measured.
	vec2 cell = floor(at / vec2(3.75, 7.0));
	float luck = fract(sin(dot(cell, vec2(12.9, 78.2))) * 43758.5);
	vec2 inside = fract(at / vec2(3.75, 7.0));
	float patch_ = step(0.8, luck) * step(0.08, inside.x) * step(inside.x, 0.9) * step(0.2, inside.y) * step(inside.y, 0.8);
	color = mix(color, color * 0.7, patch_);
	float worn = smoothstep(0.35, 0.55, fine + broad * 0.3);
	float dash = step(abs(at.x - 7.5), 0.11) * step(fract(at.y / 8.0), 0.5);
	float edge = step(abs(abs(at.x - 7.5) - 7.0), 0.09);
	color = mix(color, vec3(0.75, 0.52, 0.08), dash * worn);
	color = mix(color, vec3(0.6, 0.6, 0.55), edge * worn);
	float mud = smoothstep(5.8, 7.8, abs(at.x - 7.5) + (broad - 0.5) * 4.0);
	color = mix(color, vec3(0.16, 0.12, 0.07) * (0.8 + 0.3 * fine), mud * 0.7);
	ALBEDO = color;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
