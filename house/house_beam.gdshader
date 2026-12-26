shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Light coming in through a window, with the dust in it.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(1.0, 0.78, 0.5);
uniform float strength = 0.075;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// UV.x is how far it has come from the window.
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float dust = 0.6 + 0.8 * texture(specks, vec2(world.x + world.z, world.y * 1.6) * 0.007 + vec2(TIME * 0.0015, TIME * 0.0007)).r;
	float near = smoothstep(4.0, 30.0, -VERTEX.z);
	ALBEDO = color * strength * pow(1.0 - UV.x, 1.3) * smoothstep(0.0, 0.5, facing) * dust * near;
}
