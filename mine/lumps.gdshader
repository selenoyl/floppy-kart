shader_type spatial;
// Lumps of ore that ride up a conveyor belt. Each one starts out at the bottom,
// with its own share of the way as INSTANCE_CUSTOM.x and the way itself as COLOR.

uniform float speed = 3.0;
uniform float far = 40.0;
varying vec3 paint;

void vertex() {
	float share = fract(INSTANCE_CUSTOM.x + TIME * speed / far);
	vec3 way = (INSTANCE_CUSTOM.yzw - 0.5) * 2.0;
	float grown = smoothstep(0.0, 0.02, share) * smoothstep(1.0, 0.98, share);
	vec3 world = (MODEL_MATRIX * vec4(VERTEX * grown, 1.0)).xyz + way * share * far;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	paint = COLOR.rgb;
}

void fragment() {
	ALBEDO = paint;
	EMISSION = paint * 0.25;
	ROUGHNESS = 0.9;
}
