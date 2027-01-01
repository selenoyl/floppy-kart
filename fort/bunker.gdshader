shader_type spatial;
render_mode unshaded;
// Everything in the bunker, in the light of its own lamps. They are worked out
// here, so that real ones don't make the whole scrapyard slower. Each corner
// knows its own paint.

const int LAMPS = 6;
uniform vec3 lamps[LAMPS];
uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
varying vec3 spot;
varying vec3 way;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 side = abs(way);
	vec2 at = side.y > 0.5 ? spot.xz : (side.x > 0.5 ? spot.zy : spot.xy);
	float rough = 0.84 + 0.2 * texture(specks, at * 0.11).r + 0.1 * texture(specks, at * 0.9).r;
	vec3 light = vec3(0.5, 0.5, 0.54) * (0.85 + 0.15 * way.y);
	for (int i = 0; i < LAMPS; i++) {
		vec3 gap = lamps[i] - spot;
		float far = length(gap);
		// A little wraps around, as it bounces off everything in there.
		float facing = max(dot(way, gap / far) * 0.7 + 0.3, 0.0);
		// One of them has seen better days.
		float on = i == 4 ? 0.82 + 0.18 * step(0.06, fract(sin(floor(TIME * 11.0) * 12.99) * 43758.5)) : 1.0;
		light += vec3(1.0, 0.83, 0.6) * on * facing * 3.0 / (1.0 + 0.3 * far * far);
	}
	// Dirt along the floor.
	light *= 0.8 + 0.2 * smoothstep(0.0, 0.5, spot.y + side.y);
	ALBEDO = COLOR.rgb * rough * light;
}
