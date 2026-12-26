shader_type canvas_item;
// Darkens the corners of the screen a little.

uniform vec3 color : source_color = vec3(0.02, 0.01, 0.05);
uniform float strength = 0.42;

void fragment() {
	float away = length((UV - 0.5) * vec2(1.25, 1.1));
	COLOR = vec4(color, strength * smoothstep(0.38, 0.86, away));
}
