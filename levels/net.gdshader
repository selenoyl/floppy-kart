shader_type spatial;
render_mode cull_disabled;
// A rubber net that dips in the middle when someone lands in it.

uniform vec3 paint : source_color = vec3(1.0, 0.45, 0.05);
uniform float squares = 14.0;
instance uniform float dip = 0.0;

void vertex() {
	vec2 from_middle = UV * 2.0 - 1.0;
	float depth = (1.0 - from_middle.x * from_middle.x) * (1.0 - from_middle.y * from_middle.y);
	VERTEX.y -= depth * (0.5 + dip * 1.6);
}

void fragment() {
	vec2 cell = abs(fract(UV * squares) - 0.5);
	float line = max(cell.x, cell.y);
	ALBEDO = paint;
	EMISSION = paint * 0.55;
	ROUGHNESS = 0.8;
	ALPHA = step(0.42, line);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
