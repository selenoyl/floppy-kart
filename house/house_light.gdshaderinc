// The afternoon sun through the windows. Real shadows only reach so far, so where the light lands is worked out
// from where the windows are.

uniform sampler2D shade : filter_linear, repeat_disable;

// Towards the sun. The same way as the light in the scene.
const vec3 TO_SUN = vec3(-0.55, 0.5, 0.67);
const float SOUTH = 212.0;
const float WEST = -252.0;
const float IN_SUN = 2.3;
const float INDOORS = 0.62;

varying vec3 world;
varying flat vec3 sun_seen;

// Six panes with bars between them.
float _window(vec2 at, vec2 from, vec2 to, float soft) {
	vec2 edge = min(at - from, to - at);
	vec2 share = (at - from) / (to - from);
	vec2 bar = abs(fract(share * vec2(2.0, 3.0) + 0.5) - 0.5) * (to - from) / vec2(2.0, 3.0);
	float inside = smoothstep(0.0, soft, edge.x) * smoothstep(0.0, soft, edge.y);
	return inside * smoothstep(0.7, 0.7 + soft, bar.x) * smoothstep(0.7, 0.7 + soft, bar.y);
}

float sun_at(vec3 p) {
	float light = 0.0;
	if (p.z > 6.0) {
		float far = (SOUTH - p.z) / TO_SUN.z;
		vec2 hit = p.xy + TO_SUN.xy * far;
		float soft = 0.25 + far * 0.012;
		if (p.x < 20.0) {
			light = _window(hit, vec2(-205.0, 37.0), vec2(-135.0, 76.0), soft) + _window(hit, vec2(-95.0, 37.0), vec2(-25.0, 76.0), soft);
		} else {
			light = _window(hit, vec2(70.0, 47.0), vec2(150.0, 76.0), soft);
		}
	}
	if (p.x < 45.0) {
		float far = (p.x - WEST) / -TO_SUN.x;
		vec2 hit = p.zy + TO_SUN.zy * far;
		float soft = 0.25 + far * 0.012;
		light += p.z > 6.0 ? _window(hit, vec2(92.0, 37.0), vec2(168.0, 76.0), soft) : _window(hit, vec2(-150.0, 42.0), vec2(-72.0, 76.0), soft);
	}
	return min(light, 1.0);
}

// How dark it is on the floor under and beside the furniture.
float floor_shade(vec3 p) {
	float dark = textureLod(shade, (p.xz + vec2(256.0, 216.0)) / vec2(512.0, 432.0), 0.0).r;
	return mix(dark, 1.0, smoothstep(0.5, 9.0, p.y));
}

void light() {
	float facing = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float is_sun = step(0.97, dot(LIGHT, sun_seen));
	// Away from the windows the light comes from everywhere, and shadows are soft.
	float sun = sun_at(world);
	float indoors = INDOORS * mix(0.45, 1.0, ATTENUATION);
	float strength = mix(ATTENUATION, mix(indoors, IN_SUN * ATTENUATION, sun), is_sun);
	DIFFUSE_LIGHT += LIGHT_COLOR * facing * strength / PI;
	float shine = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), mix(90.0, 6.0, ROUGHNESS));
	SPECULAR_LIGHT += LIGHT_COLOR * facing * strength * shine * (1.0 - ROUGHNESS) * 0.5 / PI;
}
