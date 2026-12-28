extends Node3D
## A landing boat. Throws up spray while it moves through the water, and rocks a
## little.

const ROCKS := 0.035
const FULL_SPEED := 12.0
## Seconds since it last moved, before the spray stops.
const SETTLES := 0.15

var _still := 1.0
var _age := randf() * 10.0

@onready var _spray: Array[CPUParticles3D] = [$SprayL, $SprayR]


## Called by the kart while it moves.
func roll(distance: float, _turn: float) -> void:
	if absf(distance) > 0.05:
		_still = 0.0


func _physics_process(delta: float) -> void:
	_still += delta
	_age += delta
	var is_afloat := global_position.y < 1.1
	for spray in _spray:
		spray.emitting = is_afloat and _still < SETTLES
	rotation = Vector3(sin(_age * 1.7) * ROCKS, 0.0, sin(_age * 1.25 + 1.0) * ROCKS) if is_afloat else Vector3.ZERO
