shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// Timber and iron that there is a lot of. Each piece knows the light it
// stands in, the way the rock does. INSTANCE_CUSTOM is its own color.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
uniform float power = 1.0;
varying vec3 local;
varying vec3 facing;
varying flat vec4 paint;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	local = VERTEX * size;
	facing = abs(NORMAL);
	paint = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 at = facing.y > 0.5 ? local.zx : (facing.x > 0.5 ? local.zy : local.xy);
	float grain = texture(specks, at * vec2(0.03, 0.4) + paint.rg * 7.0).r;
	vec3 color = paint.rgb * (0.7 + 0.5 * grain * paint.a);
	vec3 way = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 light = vec3(0.30, 0.28, 0.35) * (0.7 + 0.3 * way.y);
	light += (COLOR.a * power * vec3(1.65, 1.05, 0.52) + COLOR.rgb * 1.15) * (0.75 + 0.25 * way.y);
	ALBEDO = color;
	EMISSION = color * light;
	ROUGHNESS = 0.95;
}
