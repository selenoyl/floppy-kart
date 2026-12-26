shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Big clumps of leaves. The color of a corner says how light its leaf is, and
// whether it is the tip. No holes in it, so nothing has to be drawn twice.

uniform vec3 deep : source_color = vec3(0.07, 0.13, 0.03);
uniform vec3 green : source_color = vec3(0.26, 0.42, 0.08);
uniform vec3 gold : source_color = vec3(0.86, 0.66, 0.12);
// How many of the clumps have turned.
uniform float autumn = 0.35;
varying float own;

void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	own = fract(sin(dot(floor(middle), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	float gust = sin(TIME * 1.1 + middle.x * 0.05 + middle.z * 0.04);
	VERTEX.xz += VERTEX.y * gust * 0.025;
	VERTEX.y += COLOR.g * sin(TIME * 2.6 + VERTEX.x * 9.0 + own * 20.0) * 0.035;
}

void fragment() {
	float turned = smoothstep(1.0 - autumn - 0.15, 1.0 - autumn + 0.15, own + (COLOR.r - 0.6) * 0.35);
	vec3 leaf = mix(green, gold, turned) * (0.55 + 0.6 * COLOR.r);
	vec3 color = mix(deep, leaf, smoothstep(0.02, 0.3, COLOR.r));
	ALBEDO = color * (0.85 + 0.3 * COLOR.g);
	// Both sides of a leaf are lit the same.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 1.0;
	// The low sun shines through them.
	vec3 sun = normalize((VIEW_MATRIX * vec4(-0.92, 0.36, 0.16, 0.0)).xyz);
	float through = pow(max(dot(-VIEW, sun), 0.0), 3.0);
	EMISSION = leaf * vec3(1.2, 1.0, 0.45) * (0.1 + through * 0.85) * COLOR.r;
}
