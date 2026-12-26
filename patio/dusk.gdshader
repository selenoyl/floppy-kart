shader_type spatial;
// The sky over the patio at sunset. It is a dome, not the level's own sky, as
// that would light up the Break Room as well. Always behind everything.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform vec3 sun = vec3(-0.35, 0.16, 0.92);
uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying vec3 way;

void vertex() {
	way = VERTEX;
	// Around the camera, wherever that goes.
	vec4 there = VIEW_MATRIX * vec4(CAMERA_POSITION_WORLD + VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * there;
	POSITION.z = -POSITION.w * 0.99999;
}

void fragment() {
	vec3 look = normalize(way);
	float up = max(look.y, 0.0);
	float near_sun = dot(normalize(look.xz), normalize(sun.xz)) * 0.5 + 0.5;
	vec3 low = mix(vec3(0.62, 0.3, 0.42), vec3(1.25, 0.55, 0.18), pow(near_sun, 3.0));
	vec3 middle = mix(vec3(0.3, 0.22, 0.46), vec3(0.78, 0.33, 0.38), pow(near_sun, 2.0));
	vec3 color = mix(low, middle, smoothstep(0.0, 0.22, up));
	color = mix(color, vec3(0.07, 0.08, 0.24), smoothstep(0.12, 0.75, up));
	vec2 at = look.xz / (up + 0.2);
	float puff = texture(specks, at * vec2(0.03, 0.1)).r * 0.65 + texture(specks, at * vec2(0.09, 0.3) + 0.4).r * 0.35;
	float cloud = smoothstep(0.52, 0.66, puff) * smoothstep(0.02, 0.12, up) * smoothstep(0.7, 0.3, up);
	color = mix(color, mix(vec3(0.42, 0.24, 0.42), vec3(1.4, 0.62, 0.32), pow(near_sun, 2.0)), cloud * 0.75);
	float facing = dot(look, normalize(sun));
	color += vec3(1.0, 0.55, 0.2) * (smoothstep(0.9975, 0.9982, facing) * 3.0 + pow(max(facing, 0.0), 40.0) * 0.5);
	// The first stars.
	vec2 grid = look.xz / (look.y + 0.4) * 38.0;
	float star = fract(sin(dot(floor(grid), vec2(12.99, 78.23))) * 43758.5);
	color += step(0.988, star) * smoothstep(0.22, 0.05, length(fract(grid) - 0.5)) * smoothstep(0.35, 0.8, up) * 0.8;
	ALBEDO = color;
}
