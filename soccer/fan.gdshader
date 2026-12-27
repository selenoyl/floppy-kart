shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// A dummy in the stands. They sway a little, and jump and wave after a goal.

uniform vec3 shirt : source_color;
uniform float cheer = 0.0;

varying vec3 paint;

void vertex() {
	float when = TIME * mix(7.0, 11.0, INSTANCE_CUSTOM.y) + INSTANCE_CUSTOM.x * 40.0;
	float arms = COLOR.b;
	float up = max(sin(when), 0.0);
	// Arms hang down until there is something to cheer about.
	float raised = mix(-0.32, 0.42, cheer) * arms;
	VERTEX.y += raised + up * 0.55 * cheer * INSTANCE_CUSTOM.w;
	VERTEX.x += arms * sign(VERTEX.x) * sin(when * 0.5) * 0.12 * cheer;
	VERTEX.x += VERTEX.y * 0.05 * sin(TIME * 1.3 + INSTANCE_CUSTOM.x * 20.0);
	vec3 skins = INSTANCE_CUSTOM.z < 0.3 ? vec3(0.95, 0.6, 0.06) : INSTANCE_CUSTOM.z < 0.55 ? vec3(0.9) : INSTANCE_CUSTOM.z < 0.8 ? vec3(0.85, 0.42, 0.12) : vec3(0.35, 0.65, 0.3);
	paint = mix(shirt * mix(0.7, 1.05, INSTANCE_CUSTOM.y), skins, max(COLOR.r, COLOR.b));
	paint = mix(paint, vec3(0.01), COLOR.g);
}

void fragment() {
	ALBEDO = paint;
}
