extends Node3D
## Goes round and round the works all day, by the level's clock.

const TILT := 0.2

@export var middle := Vector3(0, 90, 0)
@export var radius := Vector2(150, 150)
@export var speed := 16.0
@export var delay := 0.0

@onready var _level: RaceTrack = owner


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## See Welder.
func loose_parts() -> Array[Node3D]:
	return []


func _process(_delta: float) -> void:
	var angle := (_level.time + delay) * speed / ((radius.x + radius.y) / 2.0)
	var at := middle + Vector3(cos(angle) * radius.x, sin(angle * 2.0) * 7.0, sin(angle) * radius.y)
	var way := Vector3(-sin(angle) * radius.x, 0.0, cos(angle) * radius.y).normalized()
	global_transform = Transform3D(Basis.looking_at(way) * Basis.from_euler(Vector3(0.0, 0.0, -TILT)), at)
