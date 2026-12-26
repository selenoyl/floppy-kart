extends Node3D
## Goes round and round: propellers, rotors and the radar.

@export var axis := Vector3.UP
## Turns per second.
@export var speed := 0.2


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## See Welder.
func loose_parts() -> Array[Node3D]:
	return []


func _process(delta: float) -> void:
	rotate_object_local(axis, speed * TAU * delta)
