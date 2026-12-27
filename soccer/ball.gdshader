shader_type spatial;
// A soccer ball: twelve black patches among twenty white ones, with seams.

uniform vec3 pale : source_color = vec3(0.95);
uniform vec3 dark : source_color = vec3(0.05, 0.05, 0.06);

varying vec3 at;

void vertex() {
	at = normalize(VERTEX);
}

void fragment() {
	const float g = 1.6180339887;
	vec3 p = abs(normalize(at));
	// Patches: 12 around the corners of an icosahedron.
	float scale = 1.0 / sqrt(1.0 + g * g);
	float a = dot(p, vec3(0.0, 1.0, g) * scale);
	float b = dot(p, vec3(1.0, g, 0.0) * scale);
	float c = dot(p, vec3(g, 0.0, 1.0) * scale);
	float patch = max(a, max(b, c));
	// And 20 around the corners of a dodecahedron.
	float k = 1.0 / sqrt(3.0);
	float best = dot(p, vec3(k));
	float second = -1.0;
	vec3 others = vec3(dot(p, vec3(0.0, g, 1.0 / g) * k), dot(p, vec3(1.0 / g, 0.0, g) * k), dot(p, vec3(g, 1.0 / g, 0.0) * k));
	for (int i = 0; i < 3; i++) {
		second = max(second, min(best, others[i]));
		best = max(best, others[i]);
	}
	// Mirror images across the planes where p was folded.
	vec3 one = vec3(0.0, g, 1.0 / g) * k;
	vec3 two = vec3(1.0 / g, 0.0, g) * k;
	vec3 three = vec3(g, 1.0 / g, 0.0) * k;
	vec3 mx = p * vec3(-1.0, 1.0, 1.0);
	vec3 my = p * vec3(1.0, -1.0, 1.0);
	vec3 mz = p * vec3(1.0, 1.0, -1.0);
	float other = max(dot(mx, vec3(k)), max(dot(my, vec3(k)), dot(mz, vec3(k))));
	other = max(other, max(dot(my, one), dot(mz, one)));
	other = max(other, max(dot(mx, two), dot(mz, two)));
	other = max(other, max(dot(mx, three), dot(my, three)));
	second = max(second, other);
	float edge = patch - best - 0.0165;
	float blur = max(fwidth(patch) + fwidth(best), 0.002);
	float is_dark = smoothstep(-blur, blur, edge);
	float seam = 1.0 - smoothstep(0.011, 0.011 + blur, best - second);
	vec3 color = mix(pale, pale * 0.5, seam * 0.8);
	ALBEDO = mix(color, dark, is_dark);
	ROUGHNESS = 0.45;
}
