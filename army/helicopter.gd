extends Node3D
## Flies rounds over the base all day. Nobody knows who is in it.

const SPEED := 13.0
const TILT := 0.22

@export var middle := Vector3(60, 34, 60)
@export var radius := Vector2(120, 80)

@onready var _level: RaceTrack = owner


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## The blades spin by themselves. See Welder.
func loose_parts() -> Array[Node3D]:
	return []


func _process(_delta: float) -> void:
	var angle := _level.time * SPEED / ((radius.x + radius.y) / 2.0)
	var at := middle + Vector3(cos(angle) * radius.x, sin(angle * 3.0) * 2.0, sin(angle) * radius.y)
	var way := Vector3(-sin(angle) * radius.x, 0.0, cos(angle) * radius.y).normalized()
	# Nose down and leaning into the bend, like the big ones do.
	global_transform = Transform3D(Basis.looking_at(way) * Basis.from_euler(Vector3(-TILT, 0.0, -TILT)), at)
