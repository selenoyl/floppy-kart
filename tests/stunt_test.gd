extends "res://tests/kart_test.gd"
## Drifting, boosts, ramps, tipping over and the tuning sliders.
## Run: godot --headless --fixed-fps 60 --path . -s tests/stunt_test.gd


func _test_kart(stats: Resource) -> void:
	for side in ["steer_left", "steer_right"]:
		await _test_drift(stats, side)
	await _test_ramp("small ramp", Vector3(-45, 1, 48), 0.25)
	await _test_ramp("big ramp", Vector3(42, 1, 52), 0.6)
	await _test_flipper()
	await _test_self_righting()


func _test_drift(stats: Resource, side: String) -> void:
	var way := 1.0 if side == "steer_left" else -1.0
	await _restart(Vector3(12 * way - 8, 1, 45))
	await _hold(["accelerate"], 1.2)
	for action in ["accelerate", side, "drift"]:
		Input.action_press(action)
	var entry_speed: float = _kart.linear_velocity.length()
	var turned := 0.0
	var most_slide := 0.0
	var slowest := 99.0
	var highest := 0.0
	for i in 120:
		await physics_frame
		turned += _kart.angular_velocity.y * way / 60.0
		highest = maxf(highest, _kart.global_position.y)
		most_slide = maxf(most_slide, absf(_kart.linear_velocity.dot(_kart.global_basis.x)))
		slowest = minf(slowest, _kart.linear_velocity.length())
	var speed: float = _kart.linear_velocity.length()
	_check("drifts " + side, _kart.drift_side == way and turned > 1.5 and most_slide > 3.0,
			"turned %.0f deg, slide %.1f, slowest %.1f, now %.1f m/s, hop %.2f m" % [rad_to_deg(turned), most_slide, slowest, speed, highest])
	_check("keeps its speed", slowest > entry_speed * 0.85, "entered at %.1f m/s" % entry_speed)
	_check("does not spin out", most_slide < stats.top_speed * 0.8)
	_check("earns a boost", _kart.boost_level() >= 1, "level %d" % _kart.boost_level())
	Input.action_release("drift")
	Input.action_release(side)
	var fastest := 0.0
	for i in 60:
		await physics_frame
		fastest = maxf(fastest, _kart.forward_speed())
	_check("boost beats top speed", fastest > stats.top_speed * 1.05, "%.1f m/s" % fastest)


func _test_ramp(what: String, from: Vector3, least_air: float) -> void:
	await _restart(from)
	Input.action_press("accelerate")
	var air := 0.0
	var longest := 0.0
	var worst := 1.0
	var highest := 0.0
	for i in 240:
		await physics_frame
		air = air + 1.0 / 60.0 if _kart.wheels_on_ground == 0 else 0.0
		longest = maxf(longest, air)
		highest = maxf(highest, _kart.global_position.y)
		worst = minf(worst, _kart.global_basis.y.y)
		if _kart.global_position.z < -50.0:
			break
	_check("jumps the " + what, longest > least_air, "%.2f s in the air, %.1f m high" % [longest, highest])
	_check("lands upright", worst > 0.5, "worst tilt %.0f deg" % rad_to_deg(acos(worst)))
	_check("stays in the box", highest < 9.0 and _kart.global_position.y > -0.5)


func _test_flipper() -> void:
	await _restart(Vector3(30.75, 1, 12))
	Input.action_press("accelerate")
	var worst := 1.0
	for i in 200:
		await physics_frame
		worst = minf(worst, _kart.global_basis.y.y)
	print("  info flipper tilts it %.0f deg" % rad_to_deg(acos(worst)))


func _test_self_righting() -> void:
	await _restart(Vector3(0, 1, 10))
	_kart.global_transform = Transform3D(Basis(Vector3.FORWARD, PI), Vector3(0, 1.5, 10))
	await _wait(1.5)
	_check("stays tipped for a moment", _kart.global_basis.y.y < 0.4)
	await _wait(3.5)
	_check("rights itself", _kart.global_basis.y.y > 0.95)


func _test_once() -> void:
	var panel: Control = _box.get_node("HUD/Tuning")
	_press("toggle_tuning")
	await _wait(0.1)
	_check("tuning panel opens", panel.visible)
	var stats: Resource = _kart.stats
	var speed: float = stats.top_speed
	var weight: float = stats.mass
	panel._sliders["top_speed"].value = 40.0
	panel._sliders["mass"].value = 500.0
	_check("sliders change the kart", is_equal_approx(stats.top_speed, 40.0) and is_equal_approx(_kart.mass, 500.0))
	panel._undo()
	_check("undo restores it", is_equal_approx(stats.top_speed, speed) and is_equal_approx(_kart.mass, weight))
