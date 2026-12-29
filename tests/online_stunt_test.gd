extends "res://tests/online_test.gd"
## Two copies of the game in the Stunt Bowl: the guest drives through the big
## loop while robots play around them. Add "-- lag" for a poor connection.
## Run: godot --headless --path . -s tests/online_stunt_test.gd

var _link: Node


func _level() -> int:
	return Tracks.STUNTS


func _uses_grey_box() -> bool:
	return false


func _first_port() -> int:
	return 28060 + 200 * int(OS.get_environment("N"))


func _robots() -> int:
	return 4


func _initialize() -> void:
	_link = load("res://tests/test_link.gd").new()
	_link.name = "Link"
	root.add_child(_link)
	super()


func _host_plays(me: Node, guest: Node) -> void:
	var bowl: Node = _game._level
	_check("four robots come along", bowl._robots.size() == 4)
	_check("everyone sits in a kart", me.kart != null and guest.kart != null and me.kart != guest.kart)
	_check("both see the film first", bowl.is_opening())
	await _until(func() -> bool: return not bowl.is_opening(), 16.0)
	me.kart.place_at(Vector3(-30, 0.6, 72), 0.0)
	guest.kart.place_at(Vector3(-43, 0.6, 68), 0.0)
	for robot: Array in bowl._robots.values():
		robot[1].get_node("Brain")._pause = 9.0
	await _wait(1.0)
	_link.take_turn.rpc(1)
	var highest := 0.0
	var until := Time.get_ticks_msec() + 9000
	while Time.get_ticks_msec() < until and not _link.notes.has("done"):
		await physics_frame
		if guest.kart:
			highest = maxf(highest, guest.kart.global_position.y)
	await _until(func() -> bool: return _link.notes.has("done"), 3.0)
	_check("the host sees the guest at the top of the loop", highest > 14.0, "%.1f m" % highest)
	_check("the guest gets round it", _link.notes.get("loops", 0) >= 1 and _link.notes.get("highest", 0.0) > 14.0, str(_link.notes))
	_check("without being put right all the time", _link.notes.get("jump", INF) < (4.0 if _lag else 2.5), "%.2f m" % _link.notes.get("jump", INF))
	_check("and sees the robots", _link.notes.get("people", 0) == 6)
	_game.back_to_menu()


func _guest_plays(me: Node, _host: Node, _sync: Node) -> void:
	await _until(func() -> bool: return _link.turn == 1, 30.0)
	var bowl: Node = _game._level
	await _until(func() -> bool: return not bowl.is_opening(), 16.0)
	var kart: Node = me.kart
	var stunt: RefCounted = bowl.shell.stunts[0]
	var next := 0
	var highest := 0.0
	var jump := 0.0
	var last: Vector3 = kart.global_position
	Input.action_press("accelerate")
	for i in 480:
		while next < stunt.frames.size() - 1 and kart.global_position.distance_to(stunt.frames[next].origin) < 4.0:
			next += 1
		var here: Vector3 = kart.global_transform.affine_inverse() * stunt.frames[next].origin
		var steer := clampf(atan2(-here.x, -here.z) * 3.0, -1.0, 1.0)
		Input.action_press("steer_left", maxf(steer, 0.0)) if steer > 0.0 else Input.action_release("steer_left")
		Input.action_press("steer_right", maxf(-steer, 0.0)) if steer < 0.0 else Input.action_release("steer_right")
		await physics_frame
		highest = maxf(highest, kart.global_position.y)
		jump = maxf(jump, last.distance_to(kart.global_position) - kart.linear_velocity.length() / 60.0)
		last = kart.global_position
		if next >= stunt.frames.size() - 1:
			break
	for action: String in ["accelerate", "steer_left", "steer_right"]:
		Input.action_release(action)
	await _wait(0.5)
	_link.report.rpc_id(1, {done = true, highest = highest, jump = jump, loops = load("res://feats/feats.gd").counts.get("loops", 0), people = bowl.sync.players.size()})
	while _game._level:
		await _wait(0.1)
