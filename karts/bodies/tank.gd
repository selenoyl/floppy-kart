extends Node3D
## Turns the treads.

const TREADS_APART := 1.2

var _rolled := Vector2.ZERO


## How far it drove and turned since last time.
func roll(distance: float, turn: float) -> void:
	_rolled += Vector2(distance - turn * TREADS_APART, distance + turn * TREADS_APART)
	$TreadL.mesh.material.set_shader_parameter("rolled", _rolled.x)
	$TreadR.mesh.material.set_shader_parameter("rolled", _rolled.y)
