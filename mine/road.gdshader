shader_type spatial;
render_mode specular_disabled;
// Packed dirt where the road lies on rock, and planks where it stands on a
// trestle. Every lamp leaves a warm pool on it.

const int SPANS = 5;
uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
uniform float power = 1.0;
uniform float lamp_from = 6.0;
uniform float lamp_gap = 27.0;
// From and to, in metres along the road.
uniform vec2 trestles[SPANS];

void fragment() {
	// UV is across from 0 to 1, and metres along.
	vec2 at = vec2(UV.x * 15.0, UV.y);
	float broad = texture(specks, at * vec2(0.03, 0.011)).r;
	float fine = texture(specks, at * 0.16).r;
	float streaks = texture(specks, at * vec2(0.4, 0.012)).r;
	vec3 dirt = mix(vec3(0.27, 0.21, 0.18), vec3(0.43, 0.34, 0.27), broad * 0.5 + streaks * 0.5) * (0.75 + 0.4 * fine);
	float rut = 0.0;
	for (int i = 0; i < 4; i++) {
		float middle = (i < 2 ? -3.0 : 3.0) + (i % 2 == 0 ? -0.85 : 0.85) + sin(at.y * 0.05) * 0.7;
		rut = max(rut, 1.0 - smoothstep(0.1, 0.42, abs(at.x - 7.5 - middle)));
	}
	dirt *= 1.0 - 0.22 * rut;
	float plank = floor(at.y / 0.62);
	float luck = fract(sin(plank * 12.99) * 43758.5);
	float grain = texture(specks, vec2(at.x * 0.02 + luck, at.y * 0.5)).r;
	float blur = fwidth(at.y);
	float join = smoothstep(0.42, 0.5, abs(fract(at.y / 0.62) - 0.5)) * (1.0 - smoothstep(0.2, 0.7, blur));
	vec3 wood = mix(vec3(0.36, 0.245, 0.15), vec3(0.55, 0.39, 0.24), luck * 0.6 + grain * 0.5) * (1.0 - 0.65 * join);
	float on_wood = 0.0;
	for (int i = 0; i < SPANS; i++) {
		on_wood = max(on_wood, step(trestles[i].x, at.y) * step(at.y, trestles[i].y));
	}
	vec3 color = mix(dirt, wood, on_wood);
	// A worn yellow line down the middle keeps the way readable.
	float dash = step(fract(at.y / 9.0), 0.45) * (1.0 - smoothstep(0.1, 0.14, abs(at.x - 7.5)));
	color = mix(color, vec3(0.95, 0.72, 0.2), dash * 0.65 * smoothstep(0.25, 0.5, fine + broad * 0.4));
	float away = abs(fract((at.y - lamp_from) / lamp_gap + 0.5) - 0.5) * lamp_gap;
	float pool = exp(-away * away / 60.0);
	ALBEDO = color;
	EMISSION = color * pool * power * vec3(0.95, 0.6, 0.28);
	ROUGHNESS = 1.0;
}
