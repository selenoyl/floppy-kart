extends "res://tests/kart_test.gd"
## Speed, braking, steering, walls and flipping upright.
## Run: godot --headless --fixed-fps 60 --path . -s tests/drive_test.gd


func _test_kart(stats: Resource) -> void:
	await _restart(Vector3(0, 1, 50))
	_check("settles on four wheels", _kart.wheels_on_ground == 4 and _kart.linear_velocity.length() < 0.1)
	var ride_height: float = _kart.global_position.y

	await _hold(["accelerate"], 3.5)
	var fast: float = _kart.forward_speed()
	_check("reaches top speed", fast > stats.top_speed * 0.9, "%.1f of %.1f m/s" % [fast, stats.top_speed])
	_check("drives straight", absf(_kart.global_position.x) < 0.5, "drift %.2f m" % _kart.global_position.x)

	var before: Vector3 = _kart.global_position
	await _hold(["brake"], fast / stats.braking)
	_check("brakes to a stop", absf(_kart.forward_speed()) < 2.0, "took %.1f m" % before.distance_to(_kart.global_position))
	await _hold(["brake"], 1.0)
	_check("reverses", _kart.forward_speed() < -stats.reverse_speed * 0.8)

	for side in ["steer_left", "steer_right"]:
		# Starts where a full circle misses the walls and cones.
		await _restart(Vector3(10 if side == "steer_left" else -25, 1, 45))
		await _hold(["accelerate"], 1.0)
		var yaw := 0.0
		var lowest_up := 1.0
		var side_slide := 0.0
		for action in ["accelerate", side]:
			Input.action_press(action)
		for i in 180:
			await physics_frame
			yaw += _kart.angular_velocity.y / 60.0
			lowest_up = minf(lowest_up, _kart.global_basis.y.y)
			side_slide = maxf(side_slide, absf(_kart.linear_velocity.dot(_kart.global_basis.x)))
		var turned_right_way := yaw > 1.5 if side == "steer_left" else yaw < -1.5
		_check(side, turned_right_way, "turned %.0f deg, slide %.1f m/s" % [rad_to_deg(yaw), side_slide])
		_check("does not spin out", side_slide < stats.top_speed * 0.4)
		_check("stays upright", lowest_up > 0.8, "worst lean %.0f deg" % rad_to_deg(acos(lowest_up)))

	await _restart(Vector3(0, 1, -30))
	await _hold(["accelerate"], 3.0)
	var at: Vector3 = _kart.global_position
	_check("wall stops it", at.z > -60.0 and at.y > -0.5 and at.y < 4.0, str(at.snappedf(0.1)))

	await _restart(Vector3(0, 1, 10))
	_kart.global_transform = Transform3D(Basis(Vector3.FORWARD, PI), Vector3(0, 1.5, 10))
	await _wait(1.0)
	_check("driver falls out upside down", _player.kart == null)
	# Out of the way, so the kart doesn't land on them.
	_player.place_at(Vector3(3, 0.1, 10), 0.0)
	_press("reset_kart")
	await _wait(1.5)
	_check("reset flips it upright", _kart.global_basis.y.y > 0.95 and absf(_kart.global_position.y - ride_height) < 0.1)


func _test_once() -> void:
	await _restart(Vector3(0, 1, 10))
	var old: Resource = _kart.stats
	_press("next_kart")
	await _wait(0.2)
	_check("next kart button", _kart.stats != old)
	var engine: AudioStreamPlayer3D = _kart.get_node("Sounds/Engine")
	_check("an ordinary kart rumbles, even at rest", engine.playing and "engine.wav" in engine.stream.resource_path)
	_kart.stats = load("res://karts/stats/ohmy.tres")
	await _restart(Vector3(0, 1, 10))
	await _wait(1.0)
	var is_quiet := not engine.playing
	var low := engine.pitch_scale
	await _hold(["accelerate"], 1.5)
	_check("an electric one whines, and only on the move", is_quiet and engine.playing and "electric.wav" in engine.stream.resource_path and engine.pitch_scale > low + 0.4, "pitch %.2f to %.2f" % [low, engine.pitch_scale])
