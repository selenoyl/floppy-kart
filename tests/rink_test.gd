extends SceneTree
## The roller rink: its ramps, its points, the mirror ball, and a whole match
## between robots. Run: godot --headless --fixed-fps 60 --path . -s tests/rink_test.gd

var _failures := 0
var _rink: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings: Script = load("res://menu/settings.gd")
	settings.keeps_changes = false
	settings.laps = 1
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 4)
	var only := OS.get_environment("ONLY")
	if only != "match":
		settings.robots = 0
		_open()
		_rink.starts_by_itself = false
		root.add_child(_rink)
		_rink._start_match()
		await _wait(3.2)
		await _test_ramps()
		await _test_hits()
		await _test_ball()
		_rink.free()
	if only != "ramps":
		settings.robots = 7
		_open()
		root.add_child(_rink)
		await _test_match()
	print("%d failure(s)" % _failures)
	quit(1 if _failures else 0)


func _open() -> void:
	_rink = load("res://rink/roller_rink.tscn").instantiate()


func _test_ramps() -> void:
	var kart: RigidBody3D = _rink.player.kart
	_check("the match is on", _rink.game.is_on())
	await _drive("Neon loop", Vector3(-25, 0.6, 26), 0.0, -25.0, 0)
	await _drive("Skate jump", Vector3(23, 0.6, 44), 0.0, 23.0, 0)
	_check("through the hoop on the way", "Hoop" in _rink.score.names, str(_rink.score.names))
	await _drive("Spine", Vector3(27, 0.6, -36), PI / 2.0, -36.0, 2)
	_forget()
	kart.place_at(Vector3(21, 0.6, -49), 0.0)
	await _wait(1.5)
	_check("the spring goes through the ring", "Hoop" in _rink.score.names, str(_rink.score.names))
	_forget()
	kart.place_at(Vector3(10, 0.6, -20), -PI / 2.0)
	kart.throttle = 0.0
	var before: int = _rink.game.players[0].points
	_rink.score.add("Test", 500.0)
	await _wait(3.5)
	_check("a landed combo counts for the match", _rink.game.players[0].points >= before + 500, "%d" % (_rink.game.players[0].points - before))


## Straight along x or z, until the stunt has counted.
func _drive(called: String, from: Vector3, yaw: float, line: float, axis: int) -> void:
	var kart: RigidBody3D = _rink.player.kart
	_forget()
	kart.place_at(from, yaw)
	var highest := 0.0
	var next := 0
	var stunt: RefCounted = _rink.shell.stunts.filter(func(one: RefCounted) -> bool: return one.name == called)[0]
	for i in 420:
		var goal := kart.global_position - Basis(Vector3.UP, yaw).z * 12.0
		goal[axis] = line
		if called == "Neon loop":
			while next < stunt.frames.size() - 1 and kart.global_position.distance_to(stunt.frames[next].origin) < 4.0:
				next += 1
			goal = stunt.frames[next].origin
		var here: Vector3 = kart.global_transform.affine_inverse() * goal
		kart.steer = clampf(atan2(-here.x, -here.z) * 3.0, -1.0, 1.0)
		kart.throttle = 1.0
		await physics_frame
		highest = maxf(highest, kart.global_position.y)
		if called in _rink.score.names:
			break
	_check("%s counts" % called, called in _rink.score.names and _rink.player.kart == kart, "%.1f m, %s, %s" % [highest, _rink.score.names, kart.global_position])


func _test_hits() -> void:
	var mine: RefCounted = _rink.game.players[0]
	var kart: RigidBody3D = _rink.player.kart
	var skater: Node3D = _rink.crowd.people[0]
	_forget()
	var before: int = mine.points
	# This one doesn't see it coming. Usually they may jump aside.
	var brain: Node = skater.get_node("Brain")
	for tries in 4:
		if mine.hits > 0:
			break
		_forget()
		before = mine.points
		skater.place_at(Vector3(-5, 0.1, -54), 0.0)
		kart.place_at(Vector3(6, 0.6, -54), PI / 2.0)
		kart.shift(Vector3.ZERO, Quaternion.IDENTITY, Vector3(-16, 0, 0))
		brain._danger = kart
		brain._is_diver = false
		brain._is_freezer = false
		for i in 90:
			kart.throttle = 1.0
			var here: Vector3 = kart.global_transform.affine_inverse() * skater.global_position
			kart.steer = clampf(atan2(-here.x, -here.z) * 3.0, -1.0, 1.0)
			await physics_frame
			if mine.hits > 0:
				break
	_check("running a skater over gives points", mine.hits > 0 and mine.points - before >= 100, "%d hits, %d" % [mine.hits, mine.points - before])
	var there: Array = _rink.crowd.people.filter(func(person: Node3D) -> bool: return _rink.crowd.is_awake(person))
	var places := []
	for person: Node3D in there:
		places.append(person.global_position)
	await _wait(4.0)
	var moved := 0
	for i in places.size():
		moved += int(there[i].global_position.distance_to(places[i]) > 6.0)
	_check("the others skate about", moved >= places.size() - 2 and places.size() > 4, "%d of %d" % [moved, places.size()])


func _test_ball() -> void:
	_forget()
	var ball: RigidBody3D = _rink.ball
	var home := ball.global_position
	load("res://levels/malfunction.gd").start(_rink)
	var lowest := INF
	var gone := 0.0
	for i in 60 * 18:
		await physics_frame
		lowest = minf(lowest, ball.global_position.y)
		gone = maxf(gone, (ball.global_position - home).slide(Vector3.UP).length())
	_check("the mirror ball comes down and rolls about", lowest < 3.2 and gone > 15.0, "%.1f m high, %.1f m away" % [lowest, gone])
	await _wait(18.0)
	_check("and is pulled back up", ball.global_position.distance_to(home) < 0.2 and ball.freeze, str(ball.global_position))


func _test_match() -> void:
	var is_over := [false]
	_rink.race_over.connect(func() -> void: is_over[0] = true)
	var out := 0
	var lowest := 0.0
	for i in 60 * 145:
		await physics_frame
		for slot: int in _rink._robots:
			var at: Vector3 = _rink._robots[slot][1].torso.global_position
			out += int(_rink.shell.outside_by(at) > 10.0 or at.y < -1.0)
		if is_over[0]:
			break
	var rows := []
	for who: RefCounted in _rink.game.standings():
		rows.append("%s %d points, %d out, best %d" % [_rink.name_of(who), who.points, who.hits, who.best])
	print("   ", "\n    ".join(rows))
	var scored: int = _rink.game.players.filter(func(who: RefCounted) -> bool: return who.points > 0).size()
	_check("the clock runs out and the next map comes", is_over[0])
	_check("nearly every robot scores", scored >= 6, str(scored))
	_check("nobody leaves the hall", out == 0, str(out))


func _forget() -> void:
	_rink.score.forget()
	var me: Node3D = _rink.player
	if me.kart == null:
		me.leave_world()
		me.get_in(_rink._karts[0])
	me.kart.fix()
	me.kart.stop_boosting()


func _wait(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await physics_frame


func _check(what: String, passed: bool, detail := "") -> void:
	print("%s  %s%s" % ["ok  " if passed else "FAIL", what, "  (%s)" % detail if detail else ""])
	if not passed:
		_failures += 1
