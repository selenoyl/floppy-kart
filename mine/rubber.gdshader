shader_type spatial;
// Thin pink rubber full of air. It goes in where somebody lands, bulges
// everywhere else, and wobbles for a while.

uniform vec3 paint : source_color = vec3(0.93, 0.33, 0.45);
uniform vec3 pressed_at = vec3(0.0);
uniform float pressed = 0.0;
uniform float jiggle = 0.0;
varying float dent;
varying float seam;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz;
	float away = length(world.xz - pressed_at.xz);
	dent = pressed * exp(-away * away / 22.0) * smoothstep(-0.2, 0.4, NORMAL.y);
	float bulge = min(pressed, 5.0) * 0.16 * smoothstep(3.0, 9.0, away);
	float wave = sin(away * 0.9 - TIME * 17.0) * jiggle * 0.55;
	vec3 moved = vec3(0.0, -dent + (bulge + wave) * max(NORMAL.y, 0.0), 0.0) + vec3(NORMAL.x, 0.0, NORMAL.z) * bulge * 1.5;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(moved, 0.0)).xyz;
	seam = UV.y;
}

void fragment() {
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.5);
	float line = 1.0 - smoothstep(0.006, 0.012, abs(seam - 0.5));
	ALBEDO = paint * (1.0 - 0.45 * line) * (1.0 - clamp(dent * 0.06, 0.0, 0.4));
	EMISSION = paint * (0.14 + rim * 0.35);
	ROUGHNESS = 0.35;
	SPECULAR = 0.6;
}
