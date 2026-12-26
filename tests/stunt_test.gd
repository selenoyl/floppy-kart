extends "res://tests/kart_test.gd"
## Drifting, boosts, ramps, tipping over and the tuning sliders.
## Run: godot --headless --fixed-fps 60 --path . -s tests/stunt_test.gd


func _test_kart(stats: Resource) -> void:
	for side in ["steer_left", "steer_right"]:
		await _test_drift(stats, side)
	await _test_stacking()
	await _test_tricks()
	await _test_drift_control()
	await _test_drift_swap()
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


## An item, a boost pad and a good start, one at a time and then together.
func _test_stacking() -> void:
	const PAD := 1
	const ITEM := 2
	const START := 3
	var fastest := {}
	var widest := {}
	var camera: Camera3D = _box.get_node("FollowCamera")
	for how: Array in [[ITEM], [ITEM, PAD], [ITEM, PAD, START]]:
		await _restart(Vector3(4, 1, 55))
		await _hold(["accelerate"], 1.2)
		_kart.shift(Vector3.ZERO, Quaternion.IDENTITY, -_kart.global_basis.z * (_kart.stats.top_speed - _kart.forward_speed()))
		Input.action_press("accelerate")
		for kind: int in how:
			_kart.boost(kind, 1.5)
		var stack := how.size()
		var most := 0
		fastest[stack] = 0.0
		widest[stack] = 0.0
		for i in 85:
			await physics_frame
			fastest[stack] = maxf(fastest[stack], _kart.forward_speed())
			widest[stack] = maxf(widest[stack], camera.fov)
			most = maxi(most, _kart.boosts_shown)
		_check("%d boosts at once" % stack, most == stack)
	_check("stacked boosts are faster", fastest[2] > fastest[1] * 1.08 and fastest[3] > fastest[2] * 1.04, str(fastest))
	_check("and stretch the view further", widest[2] > widest[1] + 4.0 and widest[3] > widest[2] + 3.0, str(widest))
	await _wait(1.5)
	_check("then wear off", _kart.boosts_shown == 0 and not _kart.is_boosting)


## Hopping at the end of a ramp does a trick, and landing it boosts. Hopping on
## flat ground doesn't.
func _test_tricks() -> void:
	for early: float in [-3.0, 0.5]:
		await _restart(Vector3(42, 1, 52))
		Input.action_press("accelerate")
		var tricked := 0
		var boosted := false
		var ramp_end := 11.5
		for i in 60 * 6:
			await physics_frame
			if _kart.global_position.z < ramp_end - early and not Input.is_action_pressed("drift") and tricked == 0:
				Input.action_press("drift")
			tricked = maxi(tricked, _kart.trick)
			boosted = boosted or _kart.boosts_shown > 0
		Input.action_release("drift")
		_check("a hop %.1f m %s the edge does a trick" % [absf(early), "before" if early < 0.0 else "past"], tricked > 0)
		_check("and landing it is a boost", boosted)
	await _restart(Vector3(4, 1, 45))
	Input.action_press("accelerate")
	var hopped := false
	for i in 60 * 2:
		await physics_frame
		if i % 30 == 0:
			Input.action_press("drift")
		elif i % 30 == 5:
			Input.action_release("drift")
		hopped = hopped or _kart.trick > 0
	_check("no tricks on flat ground", not hopped)


## Any slide in between straight and hard over should be easy to hold.
func _test_drift_control() -> void:
	var turns := []
	for strength: float in [0.35, 0.65, 1.0]:
		turns.append(await _drift_turning(func(_tick: int) -> float: return strength))
	_check("a stick sets how tight the drift is", turns[1] > turns[0] * 1.3 and turns[2] > turns[1] * 1.2, "%.0f, %.0f and %.0f deg/s" % turns)
	var tapping := await _drift_turning(func(tick: int) -> float: return 1.0 if tick % 24 < 6 else 0.0)
	_check("tapping a key holds it in between", tapping > turns[2] * 0.2 and tapping < turns[2] * 0.9, "%.0f deg/s" % tapping)
	var let_go := await _drift_turning(func(tick: int) -> float: return 1.0 if tick < 30 else 0.0)
	_check("letting go widens it slowly", let_go < turns[2] * 0.8, "%.0f deg/s" % let_go)


## Average turning speed in a drift after a moment to settle.
func _drift_turning(steering: Callable) -> float:
	await _restart(Vector3(4, 1, 45))
	await _hold(["accelerate"], 1.2)
	Input.action_press("accelerate")
	Input.action_press("steer_left")
	Input.action_press("drift")
	await _wait(0.2)
	var path := 0.0
	var turned := 0.0
	for tick in 100:
		Input.action_release("steer_left")
		var strength: float = steering.call(tick)
		if strength > 0.0:
			Input.action_press("steer_left", strength)
		await physics_frame
		var heading := _travel_heading()
		if tick >= 50:
			turned += wrapf(heading - path, -PI, PI)
		path = heading
	return rad_to_deg(turned) / (50 / 60.0)


func _test_drift_swap() -> void:
	await _restart(Vector3(4, 1, 45))
	await _hold(["accelerate"], 1.5)
	for action in ["accelerate", "drift", "steer_left"]:
		Input.action_press(action)
	await _wait(0.7)
	var speed: float = _kart.linear_velocity.length()
	Input.action_release("steer_left")
	Input.action_press("steer_right")
	var path := _travel_heading()
	var turned := 0.0
	var ticks := 0
	while turned > -0.2 and ticks < 120:
		await physics_frame
		ticks += 1
		var heading := _travel_heading()
		turned += wrapf(heading - path, -PI, PI)
		path = heading
	_check("swaps drift direction", ticks > 36 and ticks < 84 and _kart.drift_side == -1, "%.2f s until heading the other way" % (ticks / 60.0))
	await _wait(0.5)
	_check("keeps speed and charge", _kart.linear_velocity.length() > speed * 0.85 and _kart.boost_level() >= 1)


func _travel_heading() -> float:
	return atan2(-_kart.linear_velocity.x, -_kart.linear_velocity.z)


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
