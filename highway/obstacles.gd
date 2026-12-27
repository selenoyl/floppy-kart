extends Node
## Things standing in the road that racers should steer around.

@export var road: TrackRoad
## Each as metres along the road, metres to the right of its middle, and half
## its width.
@export var spots := PackedVector3Array()


func _ready() -> void:
	road.nuisances.append_array(Array(spots))
