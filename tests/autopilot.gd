extends RefCounted
## Drives a kart around a track by following the middle of the road.


static func drive(kart: Node, road: Node) -> void:
	var speed: float = kart.linear_velocity.length()
	var ahead: Vector3 = road.place_on(road.distance_along(kart.global_position) + 7.0 + speed * 0.45).origin
	var to_goal: Vector3 = (ahead - kart.global_position).slide(Vector3.UP)
	var angle: float = (-kart.global_basis.z).slide(Vector3.UP).signed_angle_to(to_goal, Vector3.UP)
	for action in ["accelerate", "steer_left", "steer_right"]:
		Input.action_release(action)
	Input.action_press("accelerate", 1.0 if absf(angle) < 0.5 else 0.5)
	if absf(angle) > 0.02:
		Input.action_press("steer_left" if angle > 0.0 else "steer_right", minf(absf(angle) * 2.5, 1.0))
