shader_type spatial;
// An oil barrel with its name painted round it, on two sides.

uniform vec3 paint : source_color = vec3(0.12, 0.27, 0.55);
uniform vec3 letters : source_color = vec3(0.97, 0.95, 0.88);
uniform sampler2D label : filter_linear_mipmap, repeat_disable;
uniform float radius = 0.5;
uniform vec2 label_size = vec2(0.95, 0.475);
varying vec3 skin;

void vertex() {
	skin = VERTEX;
}

void fragment() {
	// Measured round the barrel, so the letters follow it.
	vec2 at = vec2(atan(skin.x * sign(skin.z), abs(skin.z)) * radius, -skin.y) / label_size + 0.5;
	bool is_on = all(greaterThan(at, vec2(0.0))) && all(lessThan(at, vec2(1.0))) && length(skin.xz) > radius * 0.97;
	float ink = is_on ? texture(label, at).r : 0.0;
	float band = smoothstep(0.012, 0.004, abs(abs(skin.y) - 0.36));
	vec3 color = mix(paint, paint * 0.55, band);
	ALBEDO = mix(color, letters, ink);
	METALLIC = 0.2;
	ROUGHNESS = 0.45;
}
