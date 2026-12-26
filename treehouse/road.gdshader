shader_type spatial;
// What there is to drive on: worn bark, planks, or the bare wood of the slide.
// UV is across from 0 to 1, and metres along.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
// From and to in metres, for each branch.
uniform vec2 branches[5];
uniform vec2 slide = vec2(0.0);
// How many metres it is across, and whether this is the edge of the road.
uniform float width = 15.0;
uniform bool is_edge = false;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float within(vec2 stretch, float at) {
	return step(stretch.x, at) * step(at, stretch.y);
}

void fragment() {
	vec2 at = vec2(UV.x * width, UV.y);
	float broad = texture(specks, at * vec2(0.03, 0.012)).r;
	float fine = texture(specks, at * vec2(0.09, 0.13)).r;
	// Planks lie across.
	float number = floor(at.y / 0.9);
	float luck = fract(sin(number * 12.99) * 43758.5);
	float gap = abs(fract(at.y / 0.9) - 0.5) * 2.0;
	float grain = texture(specks, vec2(at.x * 0.02 + luck, at.y * 0.33)).r;
	vec3 planks = mix(vec3(0.42, 0.25, 0.13), vec3(0.66, 0.43, 0.24), luck * 0.55 + grain * 0.5) * (0.8 + 0.3 * fine);
	planks *= 1.0 - 0.7 * smoothstep(0.88, 0.96, gap);
	// Bark, worn smooth where everybody drives.
	float run = texture(specks, vec2(at.x * 0.07 + broad * 0.1, at.y * 0.008)).r;
	float cracks = texture(specks, vec2(at.x * 0.21, at.y * 0.02 + broad * 0.1)).r;
	vec3 bark = mix(vec3(0.27, 0.15, 0.08), vec3(0.62, 0.4, 0.22), smoothstep(0.25, 0.7, run * 0.6 + cracks * 0.4)) * (0.72 + 0.4 * fine);
	float side = abs(at.x - width * 0.5);
	float worn = is_edge ? 0.0 : 1.0 - smoothstep(3.2, 6.6, side + (broad - 0.5) * 3.0);
	bark = mix(bark, vec3(0.7, 0.47, 0.27) * (0.72 + 0.35 * run + 0.15 * fine), worn * 0.75);
	float mossy = smoothstep(0.52, 0.66, broad + (is_edge ? 0.16 : -0.35 + 0.08 * side));
	bark = mix(bark, vec3(0.33, 0.44, 0.12) * (0.65 + 0.6 * fine), mossy * 0.9);
	// The inside of the bark, polished by a lot of trousers.
	float shine = texture(specks, vec2(at.x * 0.05, at.y * 0.004)).r;
	vec3 smooth_wood = mix(vec3(0.8, 0.5, 0.24), vec3(0.98, 0.76, 0.44), shine) * (0.88 + 0.16 * cracks);
	float is_bark = 0.0;
	for (int i = 0; i < 5; i++) {
		is_bark = max(is_bark, within(branches[i], at.y));
	}
	float is_slide = within(slide, at.y);
	vec3 color = mix(mix(planks, bark, is_bark), smooth_wood, is_slide);
	// Leaves lying about, and light falling through those overhead.
	vec2 cell = floor(at * 0.8);
	float leaf_luck = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	vec2 in_cell = fract(at * 0.8) - 0.5;
	float turn = leaf_luck * 40.0;
	in_cell = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * in_cell;
	float leaf = step(length(in_cell * vec2(1.0, 2.1)) + abs(in_cell.x) * 0.5, 0.36) * step(0.93, leaf_luck) * (1.0 - is_slide);
	color = mix(color, leaf_luck > 0.965 ? vec3(0.85, 0.42, 0.08) : vec3(0.45, 0.5, 0.1), leaf * 0.9);
	float dapple = texture(specks, world.xz * 0.018 + vec2(TIME * 0.0025, 0.0)).r * 0.6 + texture(specks, world.xz * 0.05 - vec2(0.0, TIME * 0.004)).r * 0.4;
	color *= 0.72 + 0.55 * smoothstep(0.42, 0.58, dapple);
	ALBEDO = color;
	ROUGHNESS = mix(0.95, 0.35, is_slide);
	SPECULAR = mix(0.12, 0.45, is_slide);
}
