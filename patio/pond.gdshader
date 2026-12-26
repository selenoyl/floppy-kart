shader_type spatial;
// The pond, with the sunset in it.
render_mode specular_disabled;

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = texture(specks, world.xz * 0.16 + TIME * 0.012).r;
	float b = texture(specks, world.xz * 0.21 - TIME * 0.014).r;
	float lines = smoothstep(0.045, 0.0, abs(a - b));
	vec3 out_there = normalize(CAMERA_POSITION_WORLD - world);
	float glance = pow(1.0 - clamp(out_there.y, 0.0, 1.0), 2.0);
	vec3 color = mix(vec3(0.04, 0.2, 0.26), vec3(0.75, 0.36, 0.26), glance * 0.8);
	ALBEDO = color * 0.4;
	EMISSION = color * 0.45 + vec3(1.0, 0.7, 0.45) * lines * 0.3;
	ROUGHNESS = 0.6;
	ALPHA = 0.88;
}
