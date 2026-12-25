extends SceneTree
## Drives every kart around the test box through the real controls.
## Run: godot --headless --fixed-fps 60 --path . -s tests/drive_test.gd
## Add "-- 0" (or 1, 2) to test a single kart from the garage.

var _failures := 0
var _box: Node3D
var _kart: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_box = load("res://levels/test_box.tscn").instantiate()
	root.add_child(_box)
	_kart = _box.get_node("Kart")
	var only := OS.get_cmdline_user_args()
	var karts: Array = _box.garage if only.is_empty() else [_box.garage[int(only[0])]]
	for stats in karts:
		_kart.stats = stats
		await _test_kart(stats)
	await _test_next_kart_button()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_kart(stats: Resource) -> void:
	print("== ", stats.display_name)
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
	var event := InputEventAction.new()
	event.action = "reset_kart"
	event.pressed = true
	Input.parse_input_event(event)
	await _wait(1.5)
	_check("reset flips it upright", _kart.global_basis.y.y > 0.95 and absf(_kart.global_position.y - ride_height) < 0.1)


func _test_next_kart_button() -> void:
	var old: String = _box.get_node("HUD/KartName").text
	var event := InputEventAction.new()
	event.action = "next_kart"
	event.pressed = true
	Input.parse_input_event(event)
	await _wait(0.2)
	_check("next kart button", _box.get_node("HUD/KartName").text != old)


func _restart(point: Vector3) -> void:
	_release()
	_kart.place_at(point, 0.0)
	await _wait(1.5)


func _hold(actions: Array, seconds: float) -> void:
	_release()
	for action in actions:
		Input.action_press(action)
	await _wait(seconds)
	_release()


func _release() -> void:
	for action in ["accelerate", "brake", "steer_left", "steer_right"]:
		Input.action_release(action)


func _wait(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await physics_frame


func _check(what: String, passed: bool, detail := "") -> void:
	if not passed:
		_failures += 1
	print("  %s %s  %s" % ["ok  " if passed else "FAIL", what, detail])
