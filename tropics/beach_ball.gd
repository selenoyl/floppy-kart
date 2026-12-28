class_name BeachBall
extends LooseThing
## Light, bouncy, and it floats.

const FLOATS_AT := 0.35
const LIFT := 34.0
const DRAG := 1.6


func _physics_process(delta: float) -> void:
	super(delta)
	if sleeping or freeze or not get_multiplayer().is_server():
		return
	var under := FLOATS_AT - global_position.y
	if under > 0.0:
		linear_velocity += Vector3.UP * minf(under * 1.6, 1.0) * LIFT * delta
		linear_velocity -= linear_velocity * DRAG * delta
