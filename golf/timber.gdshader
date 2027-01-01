shader_type spatial;
// Varnished wood with the grain running along it.

uniform vec3 wood : source_color = vec3(0.62, 0.36, 0.17);
uniform float plank_length = 8.0;
// Follows the road's own coordinates rather than the world.
uniform bool is_bumper = false;
uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying vec3 local;
varying vec3 facing;

void vertex() {
	local = VERTEX;
	facing = abs(NORMAL);
}

void fragment() {
	vec2 at = is_bumper ? vec2(UV.y, UV.x * 1.4) : (facing.y > 0.5 ? local.xz : (facing.x > 0.5 ? local.zy : local.xy));
	float grain = texture(specks, at * vec2(0.012, 0.35)).r;
	float fine = texture(specks, at * vec2(0.03, 1.7)).r;
	vec3 color = wood * (0.72 + 0.35 * grain + 0.18 * fine);
	// Half a plank further, or the join would be right in the middle of every board.
	float along = at.x / plank_length + 0.5;
	float plank = floor(along);
	color *= 0.9 + 0.2 * fract(sin(plank * 12.99) * 43758.5);
	float join = abs(fract(along) - 0.5) * plank_length;
	color *= 1.0 - 0.55 * smoothstep(plank_length * 0.5 - 0.09, plank_length * 0.5 - 0.03, join);
	ALBEDO = color;
	ROUGHNESS = 0.55 + 0.25 * grain;
}
