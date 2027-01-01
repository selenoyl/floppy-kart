shader_type spatial;
// Varnished wood with the grain running along it, for many planks welded into
// one. Each corner knows its own paint and where on its plank it is.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying vec3 local;
varying vec3 facing;
varying float plank_length;
varying vec3 wood;

void vertex() {
	local = CUSTOM0.xyz;
	plank_length = CUSTOM0.w;
	facing = vec3(UV, UV2.x);
	wood = COLOR.rgb;
}

void fragment() {
	vec2 at = facing.y > 0.5 ? local.xz : (facing.x > 0.5 ? local.zy : local.xy);
	float grain = texture(specks, at * vec2(0.012, 0.35)).r;
	float fine = texture(specks, at * vec2(0.03, 1.7)).r;
	vec3 color = wood * (0.72 + 0.35 * grain + 0.18 * fine);
	float along = at.x / plank_length + 0.5;
	float plank = floor(along);
	color *= 0.9 + 0.2 * fract(sin(plank * 12.99) * 43758.5);
	float join = abs(fract(along) - 0.5) * plank_length;
	color *= 1.0 - 0.55 * smoothstep(plank_length * 0.5 - 0.09, plank_length * 0.5 - 0.03, join);
	ALBEDO = color;
	ROUGHNESS = 0.55 + 0.25 * grain;
}
