shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Glass with a grid of thin lines, or a net when there is no glass. The lines
// fade out instead of flickering when they get too thin to draw.

uniform vec3 color : source_color = vec3(0.86, 0.93, 1.0);
uniform float gap = 2.0;
uniform float line = 0.05;
uniform float line_alpha = 0.4;
uniform float fill = 0.05;

void fragment() {
	vec2 at = UV / gap;
	vec2 wide = fwidth(at);
	vec2 share = vec2(line / gap);
	vec2 drawn = max(share, wide);
	vec2 off = abs(fract(at - 0.5) - 0.5);
	vec2 hit = (1.0 - smoothstep(drawn * 0.5, drawn * 0.5 + wide, off)) * clamp(share / drawn, 0.0, 1.0);
	ALBEDO = color;
	ALPHA = clamp(fill + max(hit.x, hit.y) * line_alpha, 0.0, 1.0);
}
