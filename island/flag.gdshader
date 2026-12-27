shader_type spatial;
render_mode cull_disabled;
// Waves more the further it is from the pole. A white plus in a ring on it.

uniform vec3 color : source_color = vec3(1.0, 0.2, 0.1);
uniform vec2 size = vec2(1.5, 0.95);

void vertex() {
	float along = UV.x;
	float wave = sin(along * 7.0 - TIME * 6.5 + UV.y * 1.2);
	VERTEX.z += wave * 0.13 * along;
	VERTEX.y -= 0.1 * along * along;
	NORMAL = normalize(vec3(-cos(along * 7.0 - TIME * 6.5) * 0.6 * along, 0.0, 1.0));
}

void fragment() {
	vec2 at = (UV - 0.5) * size;
	float ring = length(at);
	vec3 paint = color;
	vec2 far = abs(at);
	float edge = fwidth(ring);
	float plus = max(step(far.x, 0.075) * step(far.y, 0.27), step(far.y, 0.075) * step(far.x, 0.27));
	paint = mix(paint, vec3(0.95), plus);
	paint = mix(paint, vec3(0.95), smoothstep(0.35, 0.35 + edge, ring) * (1.0 - smoothstep(0.4, 0.4 + edge, ring)));
	ALBEDO = paint;
	EMISSION = paint * 0.16;
	ROUGHNESS = 0.9;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
