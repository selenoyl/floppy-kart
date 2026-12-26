class_name FarThings
## Small things far away are only a dot, but each one costs the graphics card as
## much as a big one. This hides them once they are out of sight anyway.

## How far off something can be seen, for each meter it is big.
const REACH := 150.0
const CLOSEST := 45.0
## Bigger than this and it always shows.
const BIG := 3.0
## Shadows of anything smaller are too small to miss.
const LEAST_SHADOW := 0.16


## `sharp` is how many times further people can look, through a scope.
static func hide_in(top: Node, sharp := 1.0) -> void:
	for thing: GeometryInstance3D in top.find_children("*", "GeometryInstance3D", true, false):
		if thing.visibility_range_end > 0.0 or thing is CPUParticles3D or thing is Label3D or thing is Sprite3D or thing.has_meta("seen_from_afar"):
			continue
		var scale := thing.global_basis.get_scale() if thing.is_inside_tree() else Vector3.ONE
		var size := (thing.get_aabb().size * scale).length()
		if size <= 0.0 or size > BIG:
			continue
		thing.visibility_range_end = maxf(size * REACH, CLOSEST) * sharp
		if size < LEAST_SHADOW:
			thing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
