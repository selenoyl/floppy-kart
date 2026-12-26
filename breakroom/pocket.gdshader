shader_type spatial;
render_mode cull_disabled;
// The leather inside of a pool pocket. Above the felt it only goes round the
// back, so that balls can roll in from the front, which is +Z.

uniform vec3 color : source_color = vec3(0.13, 0.08, 0.06);
uniform float felt = 0.045;
uniform float half_height = 0.165;
varying vec3 skin;

void vertex() {
	skin = VERTEX;
}

void fragment() {
	if (skin.y > felt && skin.z > -0.02) {
		discard;
	}
	// Darker towards the bottom.
	ALBEDO = color * smoothstep(-half_height * 1.1, half_height, skin.y);
	ROUGHNESS = 0.8;
}
