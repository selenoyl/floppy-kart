extends "res://tests/kart_test.gd"
## The training course, done the way a new player would.
## Run: godot --headless --fixed-fps 60 --path . -s tests/training_test.gd

const DRIVING := 2
const LIMP := 4

var _course: Node


func _run() -> void:
	seed(3)
	load("res://feats/feats.gd").counts = {}
	_box = load("res://training/training.tscn").instantiate()
	_course = _box
	root.add_child(_box)
	_player = _box.get_node("Player")
	_player.get_node("PlayerInput").process_mode = Node.PROCESS_MODE_DISABLED
	var is_over := [false]
	_box.race_over.connect(func() -> void: is_over[0] = true)
	await _wait(1.0)
	_check("nothing opens by itself", _course.room == 0 and not _course._gates.any(func(gate: Node) -> bool: return gate.is_open))

	await _walk(Vector3(0, 0, -10), 6.0, true)
	await _expect("hopping over the barrier opens the first door", 1)
	await _walk(Vector3(0, 0, -20.6), 8.0)
	_player.aim = Vector3.FORWARD
	for i in 5:
		if _course.room > 1:
			break
		_player.aim = (_box.get_node("People/Sparring").global_position - _player.global_position).normalized()
		_player.swing_held = true
		_player.fists.wind_up()
		await _wait(1.3)
		_player.swing_held = false
		await _wait(0.8)
	await _expect("a haymaker opens the second", 2)

	await _wait(1.2)
	_player.place_at(_box.get_node("Props/Box2").global_position + Vector3(0, -0.4, 1.3), 0.0)
	_player.aim = Vector3.FORWARD
	_player.grab_held = true
	for i in 240:
		await physics_frame
		if _player.held:
			break
	_check("a box can be lifted", _player.held != null)
	await _wait(0.3)
	_player.use_item()
	_player.grab_held = false
	await _expect("throwing opens the third", 3)

	_player.place_at(Vector3(0, 0.1, -46), 0.0)
	await _wait(0.2)
	await _walk(Vector3(0, 0, -50.2), 3.0)
	_player.flop()
	await _expect("flopping off the ledge opens the fourth", 4, 5.0)
	await _wait(3.0)

	var kart: Node = _box.get_node("Karts/Kart1")
	_player.place_at(kart.global_position + Vector3(1.6, -0.4, 0), 0.0)
	await _wait(0.2)
	_player.interact()
	await _expect("getting into a kart opens the fifth", 5, 5.0)
	kart = _player.kart
	await _wait(1.2)

	# Round the island.
	kart.place_at(Vector3(11, -3.3, -92), 0.0)
	for i in 60 * 8:
		var from: Vector3 = kart.global_position - Vector3(0, -4, -109)
		var goal: Vector3 = from.slide(Vector3.UP).normalized().rotated(Vector3.UP, 0.7) * 11.5 + Vector3(0, -4, -109)
		kart.throttle = 1.0
		kart.steer = clampf((-kart.global_basis.z).signed_angle_to((goal - kart.global_position).slide(Vector3.UP), Vector3.UP) * 2.0, -1.0, 1.0)
		kart.drift_held = i % 170 > 40
		await physics_frame
		if _course.room > 5:
			break
	kart.drift_held = false
	await _expect("a boost from drifting opens the sixth", 6)

	kart.place_at(Vector3(-2, -3.3, -138), 0.0)
	await _drive(kart, 1.2)
	_check("the crates have powerups in them", _player.item != 0)
	_box.items.use(_player)
	await _expect("using one opens the seventh", 7, 3.0)
	_box.items.clear()
	_player.item = 0

	kart.place_at(Vector3(0, -3.3, -175.5), 0.0)
	kart.fix()
	if _player.kart == null:
		_player.get_in(kart)
	var highest := -9.0
	for i in 60 * 6:
		kart.throttle = 1.0
		kart.steer = 0.0
		var is_leaving: bool = kart.wheels_on_ground == 0 and kart.global_position.z < -200.0
		kart.drift_held = is_leaving
		await physics_frame
		highest = maxf(highest, kart.global_position.y)
		if _course.room > 7:
			break
	kart.drift_held = false
	print("   up to %.1f m" % highest)
	await _expect("a trick off the ramp opens the eighth", 8)
	kart.throttle = 0.0

	var learners: Node = _box.get_node("Karts/Learners")
	kart.place_at(Vector3(-15, -3.3, -242), 0.0)
	await _wait(3.0)
	_check("the learner is driving about", learners.linear_velocity.length() > 1.0 and learners.driver != null)
	_player.place_at(learners.global_position + Vector3(1.6, -0.4, 0), 0.0)
	_player.grab_held = true
	for i in 60 * 14:
		await physics_frame
		if _player.kart == learners:
			break
		if _player.state == 0 and _player.hanging_on == null:
			var way: Vector3 = (learners.global_position - _player.global_position).slide(Vector3.UP)
			_player.move_input = way.normalized()
			_player.aim = way.normalized()
			if learners.driver == null and way.length() < 2.2:
				_player.grab_held = false
				_player.interact()
	_player.grab_held = false
	_player.move_input = Vector3.ZERO
	await _expect("taking the learner's kart opens the last", 9, 3.0)

	kart = _player.kart
	kart.place_at(Vector3(0, -3.3, -278), 0.0)
	await _drive(kart, 2.5)
	_check("the way out is through the boxes", _course._is_done, "z %.0f" % _player.global_position.z)
	await _wait(3.5)
	_check("then it's on to a race", is_over[0] and load("res://feats/feats.gd").counts.get("trained", 0.0) == 1.0)
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _expect(what: String, room: int, seconds := 1.5) -> void:
	for i in seconds * 60.0:
		await physics_frame
		if _course.room >= room:
			break
	_check(what, _course.room == room, "in room %d" % _course.room)


func _walk(goal: Vector3, seconds: float, hops := false) -> void:
	for i in seconds * 60.0:
		var way: Vector3 = (goal - _player.global_position).slide(Vector3.UP)
		if way.length() < 0.4:
			break
		_player.move_input = way.normalized()
		if hops and absf(_player.global_position.z + 5.3) < 0.2:
			_player.jump()
		await physics_frame
	_player.move_input = Vector3.ZERO


func _drive(kart: Node, seconds: float) -> void:
	for i in seconds * 60.0:
		kart.throttle = 1.0
		kart.steer = 0.0
		await physics_frame
	kart.throttle = 0.0
