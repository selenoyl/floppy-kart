shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// Rock with flat faces, in layers. The light of lamps, crystals and the sky is
// worked out beforehand and kept in the corners: red, green and blue hold what
// never goes out, and alpha the lamps, which do. UV.x is how open the place is.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
uniform float power = 1.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	NORMAL = -normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	vec3 way = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 facing = abs(way);
	vec2 at = facing.y > 0.7 ? world.xz : (facing.x > facing.z ? world.zy : world.xy);
	float wave = sin(world.x * 0.05) * 1.6 + sin(world.z * 0.06 + 1.0) * 1.6;
	// Broad bands of a few meters, which only show on walls.
	float band = fract((world.y + wave) / 13.0) * 4.0;
	float luck = fract(sin(floor(band) * 78.2 + floor((world.y + wave) / 13.0) * 12.9) * 43758.5);
	float next = fract(sin(mod(floor(band) + 1.0, 4.0) * 78.2 + floor((world.y + wave) / 13.0 + 0.25) * 12.9) * 43758.5);
	float layers = mix(luck, next, smoothstep(0.86, 1.0, fract(band)));
	float fine = texture(specks, at * 0.035).r;
	float broad = texture(specks, vec2(world.x + world.y * 0.6, world.z - world.y * 0.4) * 0.0024).r;
	vec3 rock = mix(vec3(0.24, 0.185, 0.19), vec3(0.45, 0.33, 0.27), mix(layers, 0.45, facing.y));
	rock = mix(rock, vec3(0.27, 0.25, 0.36), smoothstep(0.42, 0.62, broad) * 0.75);
	rock *= 0.82 + 0.34 * fine;
	rock = mix(rock, vec3(0.42, 0.33, 0.27) * (0.8 + 0.35 * fine), smoothstep(0.75, 0.9, way.y) * 0.75);
	float shape = 0.70 + 0.22 * way.y + 0.16 * way.x;
	vec3 light = vec3(0.34, 0.31, 0.42) * shape * (0.35 + 0.65 * UV.x);
	light += COLOR.a * 2.0 * power * vec3(1.65, 1.05, 0.52);
	light += COLOR.rgb * 2.0 * vec3(1.15);
	ALBEDO = rock;
	EMISSION = rock * light;
	ROUGHNESS = 1.0;
}
