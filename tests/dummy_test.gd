extends "res://tests/kart_test.gd"
## Walking, jumping, going limp, getting up, and getting in and out of karts.
## Run: godot --headless --fixed-fps 60 --path . -s tests/dummy_test.gd


func _init() -> void:
	_empty_box = false


func _test_kart(stats: Resource) -> void:
	await _test_in_and_out()
	await _test_bail_out()
	await _test_wall(stats)
	await _test_run_over(stats)


func _test_in_and_out() -> void:
	await _restart(Vector3(0, 1, 10))
	_check("starts in the kart", _player.kart == _kart)
	var hip: Vector3 = _kart.to_local(_player.torso.global_position)
	_check("sits in the seat", hip.distance_to(_kart.stats.seat) < 0.5, str(hip.snappedf(0.01)))
	_press("interact")
	await _wait(0.5)
	_check("gets out on foot", _player.kart == null and _player.state == _player.State.ON_FOOT and _player.is_on_floor())
	_press("interact")
	await _wait(0.2)
	_check("gets back in", _player.kart == _kart)


func _test_bail_out() -> void:
	await _restart(Vector3(0, 1, 40))
	await _hold(["accelerate"], 1.5)
	_press("interact")
	await _wait(0.2)
	_check("bails out limp at speed", _player.kart == null and _player.state == _player.State.LIMP)
	await _check_gets_up("bailing out")
	await _wait(2.0)
	_check("empty kart rolls to a stop", _kart.linear_velocity.length() < 0.5)


func _test_wall(stats: Resource) -> void:
	await _restart(Vector3(0, 1, 10))
	await _wait(2.0)
	Input.action_press("accelerate")
	var ticks := 0
	while _player.kart and ticks < 360:
		await physics_frame
		ticks += 1
	_check("wall throws the driver out", _player.kart == null, "kart at z %.1f" % _kart.global_position.z)
	_release()
	await _check_gets_up("the wall", stats.top_speed * 1.6)


func _test_run_over(stats: Resource) -> void:
	var victim: Node = _box.get_node("People/Person0")
	victim.place_at(Vector3(0, 0.1, 10), 0.0)
	await _restart(Vector3(0, 1, 45))
	Input.action_press("accelerate")
	var speed := 0.0
	var ticks := 0
	while victim.state != victim.State.LIMP and ticks < 300:
		ticks += 1
		speed = _kart.linear_velocity.length()
		await physics_frame
	_check("launches a pedestrian", victim.state == victim.State.LIMP)
	await _wait(0.15)
	var after: float = _kart.linear_velocity.length()
	_check("driver stays in", _player.kart == _kart)
	_check("costs some speed", after < speed * 0.95 and after > speed * 0.4, "%.1f to %.1f m/s" % [speed, after])
	_release()
	await _check_gets_up("being run over", stats.top_speed * 1.8, victim)


## Watches a limp dummy for stretched joints, silly speeds and escapes, then
## checks it stands up again.
func _check_gets_up(after: String, speed_limit := 45.0, who: Node = _player) -> void:
	var fastest := 0.0
	var stretch := 0.0
	var highest := 0.0
	var ticks := 0
	while who.state != who.State.ON_FOOT and ticks < 600:
		await physics_frame
		ticks += 1
		highest = maxf(highest, who.torso.global_position.y)
		if who.state == who.State.LIMP:
			var head: Node3D = who.get_node("Parts/Head")
			stretch = maxf(stretch, absf(head.global_position.distance_to(who.torso.to_global(Vector3(0, 0.32, 0))) - 0.19))
			for part in who.get_node("Parts").get_children():
				fastest = maxf(fastest, part.linear_velocity.length())
	_check("gets up after " + after, who.state == who.State.ON_FOOT and who.global_basis.y.y > 0.99,
			"%.1f s, up to %.1f m high" % [ticks / 60.0, highest])
	_check("body holds together", fastest < speed_limit and stretch < 0.15, "fastest part %.1f m/s, neck stretch %.2f m" % [fastest, stretch])
	var at: Vector3 = who.global_position
	_check("still in the box", absf(at.x) < 60.0 and absf(at.z) < 60.0 and at.y > -0.5, str(at.snappedf(0.1)))


func _test_once() -> void:
	_player.place_at(Vector3(-20, 0.1, 30), 0.0)
	_box.get_node("FollowCamera").yaw = 0.0
	await _wait(0.3)
	var from: Vector3 = _player.global_position
	Input.action_press("move_forward")
	await _wait(2.0)
	Input.action_release("move_forward")
	var moved: Vector3 = _player.global_position - from
	_check("runs away from the camera", moved.z < -10.0 and absf(moved.x) < 0.5, str(moved.snappedf(0.1)))
	await _wait(0.6)
	_check("stops", _player.velocity.length() < 0.1)
	_press("jump")
	var highest := 0.0
	for i in 60:
		await physics_frame
		highest = maxf(highest, _player.global_position.y)
	_check("jumps", highest > 1.0 and _player.is_on_floor(), "%.2f m" % highest)
	_player.place_at(Vector3(-20, 9, 10), 0.0)
	await _wait(1.3)
	_check("long fall knocks it down", _player.state == _player.State.LIMP)
	await _check_gets_up("a long fall")
