shader_type spatial;
// The pond, with the sunset in it.
render_mode specular_disabled;

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = textureLod(specks, world.xz * 0.05 + TIME * 0.004, 2.5).r;
	float b = textureLod(specks, world.xz * 0.065 - TIME * 0.005, 2.5).r;
	float lines = smoothstep(0.02, 0.0, abs(a - b));
	vec3 out_there = normalize(CAMERA_POSITION_WORLD - world);
	float glance = pow(1.0 - clamp(out_there.y, 0.0, 1.0), 2.0);
	vec3 color = mix(vec3(0.04, 0.3, 0.38), vec3(0.85, 0.42, 0.32), glance * 0.75);
	ALBEDO = color * 0.4;
	EMISSION = color * 0.6 + vec3(1.0, 0.7, 0.45) * lines * 0.3;
	ROUGHNESS = 0.6;
	ALPHA = 0.9;
}
