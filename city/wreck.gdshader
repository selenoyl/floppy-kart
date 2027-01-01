shader_type spatial;
// Cars that burnt out. The corners say what is paint and what is glass, as in highway/paint.gdshader,
// but there is rust on everything and no glass left.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying flat vec3 own;
varying vec3 local;

void vertex() {
	own = INSTANCE_CUSTOM.rgb;
	local = VERTEX;
}

void fragment() {
	float broad = texture(specks, local.zy * 0.0095 + local.x * 0.007).r;
	float fine = texture(specks, local.zy * 0.05 + local.x * 0.035).r;
	vec3 color = mix(COLOR.rgb * 0.25, own, step(COLOR.a, 0.5));
	color = mix(color, vec3(0.23, 0.1, 0.045) * (0.6 + 0.8 * fine), smoothstep(0.42, 0.62, broad + 0.2 * (fine - 0.5)) * step(COLOR.a, 0.5));
	color = mix(color, vec3(0.02), smoothstep(0.6, 0.75, fine) * 0.5);
	ALBEDO = color;
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
}
