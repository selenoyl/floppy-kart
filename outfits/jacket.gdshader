shader_type spatial;
// Painted cloth that is drawn as if it hung a little nearer to the camera, so
// that a belt or hips swinging underneath never poke through.

uniform float room = 0.045;

void vertex() {
	vec4 place = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 nearer = PROJECTION_MATRIX * vec4(place.xyz - normalize(place.xyz) * room, 1.0);
	POSITION = PROJECTION_MATRIX * place;
	POSITION.z = nearer.z / nearer.w * POSITION.w;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.55;
}
