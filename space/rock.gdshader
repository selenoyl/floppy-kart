shader_type spatial;
// Meteor. The facets are worked out here, so the mesh can share its corners. Ore
// glows through the cracks.

uniform sampler2D specks : filter_linear_mipmap, repeat_enable;
uniform vec3 dark : source_color = vec3(0.2, 0.17, 0.165);
uniform vec3 light : source_color = vec3(0.47, 0.42, 0.39);
uniform vec3 dust : source_color = vec3(0.56, 0.5, 0.45);
uniform vec3 ore = vec3(0.12, 1.1, 0.85);
uniform float veins = 1.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 facet = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	facet = dot(facet, VIEW) < 0.0 ? -facet : facet;
	NORMAL = facet;
	vec3 out_ = (INV_VIEW_MATRIX * vec4(facet, 0.0)).xyz;
	vec3 facing = abs(out_);
	vec2 at = facing.y > 0.6 ? world.xz : facing.x > facing.z ? world.zy : world.xy;
	float broad = texture(specks, at * 0.011).r;
	float fine = texture(specks, at * 0.085).r;
	float grit = texture(specks, at * 0.37).r;
	vec3 color = mix(dark, light, smoothstep(0.3, 0.72, broad * 0.55 + fine * 0.45)) * (0.75 + 0.45 * grit);
	color = mix(color, dust * (0.8 + 0.35 * fine), smoothstep(0.72, 0.95, out_.y) * 0.75);
	float line = texture(specks, at * 0.018 + 0.37).r * 0.7 + texture(specks, at * 0.06).r * 0.3;
	float where = smoothstep(0.5, 0.62, texture(specks, world.xz * 0.006 + world.y * 0.004).r);
	float vein = (1.0 - smoothstep(0.004, 0.016 + fwidth(line), abs(line - 0.5))) * where * veins;
	ALBEDO = color * (1.0 - 0.8 * vein);
	EMISSION = ore * vein * 0.9;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
