class_name CityBrain
extends FlagBrain
## Fights for the flags in the ruins. Holds out at the windows upstairs, and
## keeps to the streets on wheels.

const WHEELS_TURN_AT := 4.0
## How close to the foot or the top of the stairs it goes before it turns.
const ON_STAIRS := 0.55


func _ready() -> void:
	super()
	turns_at = WHEELS_TURN_AT


func _find_dugout(reach: float, which: int, from := Vector3.INF) -> IslandTrenches.Spot:
	return IslandTrenches.closest_of(battle.shell.perches, battle, _dummy, reach, which, from)


func _road_to(from: Vector3, post: FlagMatch.Post) -> PackedVector2Array:
	return battle.map.drive(from, post.at)
