shader_type spatial;
// Deep furrowed bark. UV is metres around and metres along. Moss grows on top.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
uniform vec3 dark : source_color = vec3(0.13, 0.085, 0.065);
uniform vec3 light : source_color = vec3(0.43, 0.33, 0.25);
uniform vec3 moss : source_color = vec3(0.2, 0.42, 0.1);
varying vec3 world_normal;
varying vec3 world;

void vertex() {
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float wander = texture(specks, UV * vec2(0.012, 0.006)).r;
	float furrow = texture(specks, vec2(UV.x * 0.055 + wander * 0.16, UV.y * 0.0065)).r;
	float fine = texture(specks, vec2(UV.x * 0.2 + wander * 0.3, UV.y * 0.022)).r;
	float plates = smoothstep(0.32, 0.62, furrow * 0.65 + fine * 0.35);
	vec3 color = mix(dark, light, plates) * (0.72 + 0.5 * fine);
	float patchy = textureLod(specks, vec2(UV.x * 0.012, UV.y * 0.008), 3.0).r;
	// Some of it grows up the sides as well.
	color = mix(color, moss * (0.5 + 0.7 * fine), smoothstep(0.56, 0.68, patchy) * 0.7);
	color = mix(color, moss * (0.6 + 0.7 * fine), smoothstep(0.45, 0.8, world_normal.y + (patchy - 0.5) * 1.1) * 0.85);
	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
