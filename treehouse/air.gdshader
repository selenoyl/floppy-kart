shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Fireflies and falling leaves. Each one stays in a box around whoever is
// looking, coming in on one side as it goes out on the other. INSTANCE_CUSTOM
// holds three random numbers and whether it is a firefly.

uniform vec3 box = vec3(46.0, 24.0, 46.0);
uniform float clock = 0.0;
uniform float storm = 0.0;
varying float glow;
varying vec3 paint;

void vertex() {
	vec3 luck = INSTANCE_CUSTOM.rgb;
	float is_fly = INSTANCE_CUSTOM.a;
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 drift = is_fly > 0.5
		? vec3(sin(clock * 0.7 + luck.x * 40.0), sin(clock * 0.9 + luck.y * 50.0) * 0.6, cos(clock * 0.6 + luck.z * 60.0)) * 1.6
		: vec3(clock * 1.2 + sin(clock * 1.4 + luck.x * 30.0) * 1.1, -clock * (1.1 + luck.y), cos(clock * 1.1 + luck.z * 30.0) * 1.1);
	vec3 at = luck * box + drift;
	at = mod(at - eye + box * 0.5, box) - box * 0.5;
	float near = smoothstep(1.5, 4.0, length(at)) * (1.0 - smoothstep(0.75, 1.0, max(abs(at.x) / box.x, max(abs(at.y) / box.y, abs(at.z) / box.z)) * 2.0));
	// Only some of the leaves fall when there is no storm.
	near *= is_fly > 0.5 ? 1.0 : step(luck.x * luck.z, 0.16 + storm);
	vec3 corner = VERTEX;
	if (is_fly > 0.5) {
		corner = (INV_VIEW_MATRIX * vec4(VERTEX.xzy * 0.3, 0.0)).xyz;
		glow = pow(0.5 + 0.5 * sin(clock * (1.0 + luck.x) + luck.y * 60.0), 3.0);
		near *= glow;
		paint = vec3(2.4, 2.0, 0.6);
	} else {
		float turn = clock * (1.5 + luck.x * 2.0) + luck.y * 30.0;
		corner = mat3(vec3(cos(turn), 0.0, sin(turn)), vec3(sin(turn) * 0.6, 0.8, 0.0), vec3(-sin(turn), 0.0, cos(turn))) * corner;
		paint = luck.z > 0.6 ? vec3(0.85, 0.5, 0.1) : vec3(0.5, 0.55, 0.12);
	}
	VERTEX = eye + at + corner * near;
	MODELVIEW_MATRIX = VIEW_MATRIX;
}

void fragment() {
	ALBEDO = paint;
}
