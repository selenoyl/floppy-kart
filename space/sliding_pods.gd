extends Node3D
## Cargo that nobody tied down slides from one side of the hold to the other.
## Each pod is something solid, moved by the level's clock.

const EVERY := 14.0
## Chosen so that both lean on a wall when everyone comes by for the first time.
const APART := 1.0
## The higher, the longer they lean on one side before letting go.
const LEANING := 2.2
const WIDEST := 8.5
const HALF_WIDTH := 2.4
## Far enough ahead that racers head for the side it is leaving.
const LOOK_AHEAD := 1.7

@export var road: TrackRoad
@export var along: PackedFloat32Array

var _first_nuisance := 0

@onready var _level: RaceTrack = owner
@onready var _pods: Array[Node] = $Pods.get_children()


## See Welder.
func loose_parts() -> Array[Node3D]:
	var parts: Array[Node3D] = []
	parts.assign(_pods)
	return parts


func _ready() -> void:
	_first_nuisance = road.nuisances.size()
	for at in along:
		road.nuisances.append(Vector3(at, 0.0, HALF_WIDTH))
	_slide()


## Leans on the ends for a while, then lets go.
func side_at(i: int, time: float) -> float:
	return WIDEST * clampf(LEANING * sin((time - i * APART) * TAU / EVERY), -1.0, 1.0)


func _physics_process(_delta: float) -> void:
	_slide()


func _slide() -> void:
	for i in _pods.size():
		_pods[i].position.x = side_at(i, _level.time)
		road.nuisances[_first_nuisance + i].y = side_at(i, _level.time + LOOK_AHEAD)
