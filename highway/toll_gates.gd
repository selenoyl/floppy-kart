class_name TollGates
extends Node3D
## Arms across the lanes of the toll plaza. Traffic has them opened. Karts don't
## wait for that.

const NOTICED := 26.0
const OPEN := 1.45
const STIFFNESS := 46.0
const DAMPING := 5.0
## How hard a kart kicks one up.
const KICK := 26.0
const REACH := 1.6
const HALF_LANE := 2.0

@export var road: TrackRoad
## How far along the road they are.
@export var along := 0.0
## From left to right, one for each lane.
@export var sides := PackedFloat32Array()

var _angles: Array[float] = []
var _speeds: Array[float] = []
var _was_at := {}

@onready var _level: RaceTrack = owner
@onready var _arms: Array[Node] = $Arms.get_children()


## See Welder.
func loose_parts() -> Array[Node3D]:
	var parts: Array[Node3D] = []
	parts.assign(_arms)
	return parts


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_angles.resize(_arms.size())
	_angles.fill(0.0)
	_speeds.resize(_arms.size())
	_speeds.fill(0.0)


func _physics_process(delta: float) -> void:
	var traffic: HighwayTraffic = road.traffic
	for i in _arms.size():
		var goal := OPEN if traffic and traffic.is_coming(i, along, NOTICED) else 0.0
		_speeds[i] += ((goal - _angles[i]) * STIFFNESS - _speeds[i] * DAMPING) * delta
		_angles[i] += _speeds[i] * delta
		if _angles[i] < 0.0:
			_angles[i] = 0.0
			_speeds[i] = absf(_speeds[i]) * 0.3
		elif _angles[i] > 2.6:
			_angles[i] = 2.6
			_speeds[i] = -absf(_speeds[i]) * 0.3
		_arms[i].rotation.z = _angles[i]
	for kart: Kart in _level._karts:
		var at := global_transform.affine_inverse() * kart.global_position
		var was: float = _was_at.get(kart, at.z)
		_was_at[kart] = at.z
		if absf(was - at.z) > 8.0 or (was > REACH) == (at.z > REACH) or absf(at.y) > 2.5:
			continue
		for i in _arms.size():
			if absf(at.x - sides[i]) < HALF_LANE and _angles[i] < 0.9:
				_speeds[i] = KICK
				_arms[i].get_node("Snap").play()
				if multiplayer.is_server() and kart.driver:
					get_tree().call_group("feats", "credit", kart.driver, "tolls")
