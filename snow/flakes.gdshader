shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
// Snow that falls in a box around whoever looks. Each flake is a small square
// that always faces them. See Flakes.

const float BOX = 26.0;

uniform float share = 1.0;

varying float seen;

void vertex() {
	// CUSTOM0 is where in the box a flake starts, and how it swings.
	vec3 from = CUSTOM0.xyz * BOX;
	float luck = CUSTOM0.w;
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 place = from + vec3(TIME * 0.9 + sin(TIME * (0.7 + luck) + luck * 40.0) * 0.5, -TIME * (1.5 + luck), TIME * 0.35 + cos(TIME * (0.6 + luck) + luck * 70.0) * 0.5);
	place = mod(place - eye, BOX) - BOX * 0.5;
	float far = length(place);
	seen = smoothstep(BOX * 0.5, BOX * 0.36, far) * smoothstep(0.8, 1.8, far) * step(luck, share);
	float size = 0.022 + 0.022 * luck;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	VERTEX = place + eye + (right * (UV.x - 0.5) + up * (UV.y - 0.5)) * size * 2.0;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	ALBEDO = vec3(1.0);
	ALPHA = seen * smoothstep(0.5, 0.2, length(UV - 0.5)) * 0.85;
}
