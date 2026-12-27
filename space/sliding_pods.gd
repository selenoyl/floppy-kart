extends Node3D
## Cargo that nobody tied down slides into the road and back to the wall. Each pod is something solid, moved by the level's clock.

const EVERY := 14.0
const APART := 5.0
## The higher, the longer they lean on one side before letting go.
const LEANING := 2.2
const WIDEST := 9.0
## It never gets all the way across, so there is always a way past.
const NARROWEST := 3.4
const HALF_WIDTH := 2.4
## Racers steer for where it will be by the time they get there.
const LOOK_AHEAD := 1.0

@export var road: TrackRoad
@export var along: PackedFloat32Array

var _first_nuisance := 0
var _middles: Array[Transform3D] = []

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
	for pod: Node3D in _pods:
		_middles.append(pod.transform)
	_slide()


## Leans on the ends for a while, then lets go. Every other one is on the left.
func side_at(i: int, time: float) -> float:
	var share := 0.5 + 0.5 * clampf(LEANING * sin((time - i * APART) * TAU / EVERY), -1.0, 1.0)
	return lerpf(NARROWEST, WIDEST, share) * (1.0 if i % 2 else -1.0)


func _physics_process(_delta: float) -> void:
	_slide()


func _slide() -> void:
	for i in _pods.size():
		_pods[i].transform = _middles[i].translated_local(Vector3.RIGHT * side_at(i, _level.time))
		road.nuisances[_first_nuisance + i].y = side_at(i, _level.time + LOOK_AHEAD)
