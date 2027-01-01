shader_type spatial;
render_mode cull_disabled;
// Dark and cold, with a few slabs of ice on it close to the land. Knows how far
// that is from a picture, see SnowLand.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D shores : filter_linear, repeat_disable;
uniform vec4 reach;

varying vec3 at;

// Smooth patches about one unit wide.
float soft(vec2 place) {
	vec2 cell = floor(place);
	vec2 part = place - cell;
	part = part * part * (3.0 - 2.0 * part);
	return texture(noise, (cell + part + 0.5) / 256.0).r;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float ripple = soft(at.xz / 2.6 + vec2(TIME * 0.25, TIME * 0.15));
	float cross_ripple = soft(at.zx / 4.1 - vec2(TIME * 0.17, TIME * 0.21));
	vec2 where = (at.xz - reach.xy) / reach.zw;
	// The picture ends somewhere, and there is no land out there.
	float is_far = step(1.0, max(abs(where.x - 0.5), abs(where.y - 0.5)) * 2.0);
	float out_by = mix(texture(shores, where).r, 3.0, is_far) + (ripple - 0.5) * 0.03;
	float deep = smoothstep(0.95, 1.5, out_by);
	vec3 color = mix(vec3(0.2, 0.5, 0.58), vec3(0.05, 0.2, 0.33), deep);
	color += (smoothstep(0.58, 0.75, ripple * 0.5 + cross_ripple * 0.5)) * 0.09;
	float roll = fract(out_by * 9.0 + TIME * 0.1);
	float foam = smoothstep(0.88, 0.95, roll) * smoothstep(1.0, 0.96, roll) * smoothstep(1.13, 0.99, out_by) * smoothstep(0.4, 0.62, cross_ripple);
	foam = max(foam, smoothstep(0.975, 0.955, out_by + sin(TIME * 0.7) * 0.004) * step(0.93, out_by));
	// Slabs, more of them close to the land.
	// Each one a cell with straight edges around a point that drifts a little.
	vec2 cell = floor(at.xz / 7.0);
	float nearest = 9.0;
	float second = 9.0;
	vec2 which = cell;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 other = cell + vec2(float(x), float(y));
			vec2 luck = vec2(texture(noise, (other + 0.5) / 256.0).r, texture(noise, (other.yx + 40.5) / 256.0).r);
			vec2 point = other + 0.5 + (luck - 0.5) * 0.7 + 0.06 * sin(TIME * 0.35 + luck * 40.0);
			float gap = length(at.xz / 7.0 - point);
			if (gap < nearest) {
				second = nearest;
				nearest = gap;
				which = other;
			} else if (gap < second) {
				second = gap;
			}
		}
	}
	float is_there = texture(noise, (which + 90.5) / 256.0).r;
	float crowd = mix(0.55, 0.97, smoothstep(1.02, 1.55, out_by));
	float ice = step(crowd, is_there) * smoothstep(0.07, 0.085, second - nearest) * smoothstep(0.985, 1.0, out_by) * step(out_by, 1.56);
	float edge = ice * (1.0 - smoothstep(0.1, 0.15, second - nearest));
	color = mix(color, mix(vec3(0.93, 0.97, 1.0), vec3(0.6, 0.8, 0.88), edge), ice);
	ALBEDO = pow(mix(color, vec3(0.95, 0.98, 1.0), clamp(foam * (1.0 - ice), 0.0, 0.85)), vec3(2.2));
	ALPHA = mix(0.6, 0.98, clamp(deep * 2.0 + foam + ice, 0.0, 1.0));
	ROUGHNESS = mix(0.2, 0.9, ice);
	SPECULAR = 0.4;
	NORMAL = normalize(NORMAL + (1.0 - ice) * (VIEW_MATRIX * vec4((ripple - 0.5) * 0.35, 0.0, (cross_ripple - 0.5) * 0.35, 0.0)).xyz);
}
