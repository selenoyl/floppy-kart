@tool
class_name MoonRoad
extends BayRoad
## Lies on the ground like the one on the island, but without a pier.

## How close to the jump the ground starts to fall away.
const CLIFF := 9.0
const DEEPEST_VERGE := 3.0


func is_on_pier(_distance: float) -> bool:
	return false


## Where the ground falls away it stays under the wall, instead of hanging out
## over the fondue, and goes down to whatever ground there still is.
func _size_of_verge(slice: int, side: float) -> Vector2:
	var away := minf(absf(_distances[slice] - jump_from), absf(_distances[slice] - jump_to))
	if away > CLIFF or Engine.is_editor_hint():
		return super(slice, side)
	var wide := lerpf(WALL_THICKNESS, VERGE, smoothstep(CLIFF * 0.5, CLIFF, away))
	var foot := _slices[slice] * Vector3(side * (edge + wide), 0.0, 0.0)
	var drop: float = foot.y - $"../Ground".height(foot.x, foot.z) + 0.2
	return Vector2(wide, maxf(drop, VERGE_DROP) if drop < DEEPEST_VERGE else THICKNESS)


func _add_pillars() -> void:
	pass
