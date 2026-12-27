shader_type spatial;
// Planks and ropes of a rope bridge. Corners know how far along it they are and
// how far to the side. The sums are the same as in tree_bridge.gd.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
uniform float clock = 0.0;
uniform float sway = 1.0;
uniform float span = 80.0;

void vertex() {
	float mast = sin(clamp(UV2.x / span, 0.0, 1.0) * PI);
	float heave = 0.34 * sin(UV2.x * 0.16 - clock * 1.9) * mast;
	float roll = 0.035 * sin(clock * 1.25 + UV2.x * 0.045) * mast;
	VERTEX.y += (heave + UV2.y * roll) * sway;
}

void fragment() {
	float grain = texture(specks, UV * vec2(0.012, 0.35)).r;
	float fine = texture(specks, UV * vec2(0.05, 1.7)).r;
	ALBEDO = pow(COLOR.rgb, vec3(1.45)) * (0.75 + 0.4 * grain + 0.25 * fine);
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
