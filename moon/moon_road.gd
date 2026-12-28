@tool
class_name MoonRoad
extends BayRoad
## Lies on the ground like the one on the island, but without a pier.


func is_on_pier(_distance: float) -> bool:
	return false


func _add_pillars() -> void:
	pass
