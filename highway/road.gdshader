shader_type spatial;
// Five lanes of asphalt at dusk. Four of them come towards you, and the arrows say so.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
uniform float half_width = 10.0;
// Beside the road there are no lines.
uniform bool is_shoulder = false;
// Street lamps stand this far apart, in turns on the left and the right.
uniform float lamps_apart = 32.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float line(float x, float at, float wide, float blur) {
	return 1.0 - smoothstep(wide - blur, wide + blur, abs(x - at));
}

void fragment() {
	float broad = texture(specks, world.xz * 0.011).r;
	float fine = texture(specks, world.xz * 0.21).r;
	vec3 color = vec3(0.15, 0.15, 0.165) * (0.78 + 0.3 * broad + 0.22 * fine);
	float along = UV.y;
	float x = (UV.x - 0.5) * 2.0 * half_width;
	if (is_shoulder) {
		color *= 1.5;
		// Ribs that wake drivers up. They don't work.
		float rib = step(0.5, fract(along / 0.7)) * step(abs(UV.x - 0.5), 0.2);
		color *= 1.0 - 0.3 * rib * (1.0 - smoothstep(0.1, 0.5, fwidth(along)));
	} else {
		float blur = clamp(fwidth(x) * 0.7, 0.01, 0.2);
		float in_lane = abs(fract((x + 10.0) / 4.0) - 0.5) * 4.0;
		// Two dark tracks in each lane, from everyone's tires, and oil in between.
		color *= 1.0 - 0.17 * (1.0 - smoothstep(0.15, 0.55, abs(in_lane - 0.85))) - 0.1 * (1.0 - smoothstep(0.0, 0.4, in_lane));
		float patch_ = step(0.62, texture(specks, floor(vec2(x / 4.0 + 2.5, along / 17.0)) * 0.173).r);
		color *= 1.0 - 0.16 * patch_;
		float worn = 0.62 + 0.38 * smoothstep(0.3, 0.55, fine);
		float dash = step(fract(along / 12.0), 0.42);
		float white = (line(x, -6.0, 0.09, blur) + line(x, -2.0, 0.09, blur) + line(x, 2.0, 0.09, blur)) * dash;
		white = max(white, line(x, 9.7, 0.1, blur));
		float yellow = line(x, 5.85, 0.08, blur) + line(x, 6.15, 0.08, blur) + line(x, -9.7, 0.1, blur);
		// Arrows for the traffic: against us in four lanes, and with us in the last.
		float number = floor((x + 10.0) / 4.0);
		float way = number > 3.5 ? 1.0 : -1.0;
		float at = (fract(along / 104.0 + number * 0.02) * 104.0 - 52.0) * way;
		float shaft = step(abs(at + 1.2), 1.6) * step(in_lane, 0.13);
		float head = step(0.4, at) * step(at, 2.4) * step(in_lane, (2.4 - at) * 0.36);
		white = max(white, max(shaft, head));
		color = mix(color, vec3(0.8, 0.8, 0.77), clamp(white, 0.0, 1.0) * worn);
		color = mix(color, vec3(0.86, 0.6, 0.08), clamp(yellow, 0.0, 1.0) * worn);
		if (along < 3.0) {
			vec2 square = floor(vec2(UV.x * 20.0, along));
			color = mix(vec3(0.05), vec3(0.86), mod(square.x + square.y, 2.0));
		}
	}
	// Light from the lamps. There are far too many of them to be real ones.
	float turn = floor(along / lamps_apart);
	float from_side = mod(turn, 2.0) < 0.5 ? -8.5 : 8.5;
	if (is_shoulder) {
		x = from_side;
	}
	vec2 off = vec2((x - from_side) / 12.0, ((fract(along / lamps_apart) - 0.5) * lamps_apart) / 13.0);
	float pool = exp(-dot(off, off) * 2.2);
	ALBEDO = color;
	EMISSION = color * vec3(1.0, 0.66, 0.3) * pool * 1.25;
	ROUGHNESS = 0.86 - 0.1 * broad;
	SPECULAR = 0.25;
}
