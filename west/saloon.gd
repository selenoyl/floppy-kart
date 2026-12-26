extends Node3D
## A saloon with a door at each end and a lot of furniture in between. Cuts the
## corner. The doors swing for anyone.

const SWINGS_FROM := 5.0
const OPEN := 1.75
const SPRING := 90.0
const DAMPING := 5.0

## How far each pair of doors is open, and how fast that is changing. Positive
## is away from the front.
var _swing: Array[float] = [0.0, 0.0]
var _speed: Array[float] = [0.0, 0.0]

@onready var _doors: Array[Node3D] = [$Front, $Back]
@onready var _level: RaceTrack = owner


## See Welder.
func loose_parts() -> Array[Node3D]:
	var parts: Array[Node3D] = []
	for doors in _doors:
		parts.append_array([doors.get_node("Left"), doors.get_node("Right")])
	return parts


func _ready() -> void:
	$Inside.body_entered.connect(_on_someone_inside)


func _physics_process(delta: float) -> void:
	var goals: Array[float] = [0.0, 0.0]
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		for i in 2:
			var local := _doors[i].global_transform.affine_inverse() * kart.global_position
			if absf(local.z) < SWINGS_FROM and absf(local.x) < 5.0 and absf(local.y) < 4.0:
				var way := -(_doors[i].global_basis.inverse() * kart.linear_velocity).z
				goals[i] = OPEN if way > 0.0 else -OPEN
	for i in 2:
		_speed[i] += ((goals[i] - _swing[i]) * SPRING - _speed[i] * DAMPING) * delta
		_swing[i] = clampf(_swing[i] + _speed[i] * delta, -OPEN, OPEN)
		_doors[i].get_node("Left").rotation.y = _swing[i]
		_doors[i].get_node("Right").rotation.y = -_swing[i]


func _on_someone_inside(body: Node3D) -> void:
	var kart := body as Kart
	if kart and kart.driver and multiplayer.is_server():
		get_tree().call_group("feats", "credit", kart.driver, "saloons")
