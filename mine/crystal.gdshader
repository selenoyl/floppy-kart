shader_type spatial;
render_mode unshaded;
// Crystals that shine by themselves, brightest at the edges and towards the tip.

varying flat vec4 paint;
varying float high;
varying vec3 way;

void vertex() {
	paint = COLOR;
	high = VERTEX.y;
	way = NORMAL;
}

void fragment() {
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
	float facet = 0.62 + 0.38 * sin(way.x * 5.0 + way.z * 9.0);
	vec3 deep = paint.rgb * paint.rgb * 0.45 + 0.03;
	ALBEDO = mix(deep, paint.rgb * 1.25 + 0.12, clamp(high * 0.55 + edge * 0.7, 0.0, 1.0)) * facet * 1.35;
}
