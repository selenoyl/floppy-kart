extends RefCounted
## Drives a kart around a track by following the middle of the road.


static func drive(kart: Node, road: Node) -> void:
	var speed: float = kart.linear_velocity.length()
	var distance: float = road.distance_along(kart.global_position)
	var ahead: Vector3 = road.place_on(distance + road.look_ahead(distance, speed)).origin
	var to_goal: Vector3 = (ahead - kart.global_position).slide(kart.up)
	var angle: float = (-kart.global_basis.z).slide(kart.up).signed_angle_to(to_goal, kart.up)
	for action in ["accelerate", "steer_left", "steer_right"]:
		Input.action_release(action)
	Input.action_press("accelerate", 1.0 if absf(angle) < 0.5 else 0.5)
	if absf(angle) > 0.02:
		Input.action_press("steer_left" if angle > 0.0 else "steer_right", minf(absf(angle) * 2.5, 1.0))
