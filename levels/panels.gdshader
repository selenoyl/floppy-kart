shader_type spatial;
// Slabs with dark joins and a bit of dirt, for floors, walls and paving.
// It follows the world, so neighbouring pieces line up.

uniform vec3 paint : source_color = vec3(0.4, 0.43, 0.45);
uniform vec2 panel_size = vec2(8.0, 8.0);
uniform float join_width = 0.05;
uniform float dirt = 0.18;
uniform float shine : hint_range(0.0, 1.0) = 0.3;
varying vec3 world;
varying vec3 world_normal;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(cell), hash(cell + vec2(1, 0)), f.x),
			mix(hash(cell + vec2(0, 1)), hash(cell + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec3 facing = abs(world_normal);
	vec2 at = facing.y > 0.5 ? world.xz : (facing.x > 0.5 ? world.zy : world.xy);
	vec2 panel = floor(at / panel_size);
	vec2 edge = (0.5 - abs(fract(at / panel_size) - 0.5)) * panel_size;
	vec2 blur = fwidth(at);
	vec2 join = 1.0 - smoothstep(vec2(join_width), vec2(join_width) + blur, edge);
	float fade = 1.0 - smoothstep(0.1, 0.5, max(blur.x, blur.y) / min(panel_size.x, panel_size.y));
	float grime = noise(at * 0.35) * 0.65 + noise(at * 1.7) * 0.35;
	vec3 color = paint * (0.94 + 0.12 * hash(panel + 7.0) * fade);
	color *= 1.0 - dirt * grime;
	color *= 1.0 - 0.35 * max(join.x, join.y) * fade;
	ALBEDO = color;
	ROUGHNESS = 1.0 - shine * (1.0 - 0.6 * grime);
}
