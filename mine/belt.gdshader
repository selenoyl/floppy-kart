shader_type spatial;
render_mode specular_disabled;
// Black rubber with chevrons that show which way it runs. UV is metres across
// and along.

uniform float speed = 8.0;
uniform vec3 paint : source_color = vec3(0.3, 0.95, 0.4);
uniform float width = 4.8;

void fragment() {
	float way = sign(speed);
	float across = abs(UV.x - width * 0.5);
	float at = fract((UV.y - TIME * speed + across * way * 0.9) / 3.0);
	float blur = fwidth(UV.y) / 3.0;
	float mark = smoothstep(0.0, 0.02 + blur, at) * (1.0 - smoothstep(0.24, 0.26 + blur, at)) * step(across, width * 0.36);
	float seam = step(0.92, fract((UV.y - TIME * speed) / 0.75)) * (1.0 - smoothstep(0.1, 0.4, fwidth(UV.y)));
	float rim = step(width * 0.5 - 0.22, across);
	vec3 color = vec3(0.09, 0.09, 0.1) * (1.0 - 0.4 * seam);
	color = mix(color, paint * 0.8, mark);
	color = mix(color, vec3(0.75, 0.55, 0.12) * (0.35 + 0.65 * step(0.5, fract(UV.y / 1.6))), rim);
	ALBEDO = color;
	EMISSION = color * (0.25 + 0.55 * mark);
	ROUGHNESS = 0.9;
}
