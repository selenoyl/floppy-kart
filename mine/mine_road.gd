@tool
class_name MineRoad
extends TrackRoad
## The road up the mine. Trestles hold it up, which the level brings itself, so
## it needs none of the usual pillars. Rails cross it at an angle, so the right
## wall has openings of its own.

@export var right_openings: Array[Vector2] = []


func _add_pillars() -> void:
	pass


func _openings_at(side: float) -> Array[Vector2]:
	return super(side) if side < 0.0 else openings + right_openings


## The slices also have to stop at the openings on the right.
func _next_slice(distance: float) -> float:
	var next := super(distance)
	for opening in right_openings:
		for stop: float in [opening.x, opening.y]:
			if distance < stop - 0.001 and next > stop:
				next = stop
	return next
