shader_type spatial;
// Trampled grass with patches of mud and the tracks of things that got lost.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world.xz;
	float near = 1.0 - smoothstep(0.1, 0.7, max(fwidth(at.x), fwidth(at.y)));
	float broad = texture(specks, at * 0.0026).r * 0.7 + texture(specks, at * 0.014).r * 0.3;
	float fine = texture(specks, at * 0.15).r;
	float blades = texture(specks, at * vec2(0.9, 0.35)).r;
	vec3 grass = mix(vec3(0.13, 0.18, 0.055), vec3(0.25, 0.28, 0.1), broad) * (0.75 + 0.3 * fine + 0.25 * (blades - 0.5) * near);
	vec3 mud = vec3(0.27, 0.2, 0.11) * (0.7 + 0.5 * fine);
	float bare = smoothstep(0.52, 0.6, broad + (fine - 0.5) * 0.16);
	// Two long wobbly pairs of ruts.
	float ruts = 0.0;
	for (int i = 0; i < 2; i++) {
		float middle = (i == 0 ? at.x * 0.35 + 40.0 : at.x * -0.2 - 60.0) + sin(at.x * 0.035 + float(i)) * 22.0;
		float gap = abs(abs(at.y - middle) - 1.4);
		ruts = max(ruts, 1.0 - smoothstep(0.25, 0.6, gap));
	}
	float cleats = 0.8 + 0.2 * step(0.5, fract(at.x * 2.2)) * near;
	vec3 color = mix(grass, mud, max(bare, ruts * 0.8));
	color *= mix(1.0, 0.75 * cleats, ruts);
	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
