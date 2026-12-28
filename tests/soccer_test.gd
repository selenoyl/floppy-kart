extends SceneTree
## Two teams, kick-offs, goals, jumping, and how a match ends.
## Run: godot --headless --fixed-fps 60 --path . -s tests/soccer_test.gd
## Add "-- walls" or "-- goals" for only half of it.

var _failures := 0
var _arena: SoccerArena


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings: Script = load("res://menu/settings.gd")
	settings.keeps_changes = false
	settings.robots = 6
	settings.laps = 2
	seed(5)
	_arena = load("res://soccer/soccer_arena.tscn").instantiate()
	root.add_child(_arena)
	await _test_kickoff()
	if not "goals" in OS.get_cmdline_user_args():
		await _test_jumping()
		await _test_walls()
	if not "walls" in OS.get_cmdline_user_args():
		await _test_goals()
		await _test_kart_calls()
		await _test_end()
	_arena.free()
	await _test_against_robots()
	print("%d failure(s)" % _failures)
	quit(1 if _failures else 0)


func _test_kickoff() -> void:
	await _until(func() -> bool: return _arena.game.phase == SoccerMatch.Phase.KICKOFF, 5.0)
	var teams := [0, 0]
	var is_right := true
	for there in _arena.game.players:
		teams[there.team] += 1
		var kart := there.dummy.kart
		var side := ArenaShell.goal_side(there.team)
		is_right = is_right and kart != null and kart.global_position.z * side > 5.0 and -kart.global_basis.z.z * side < -0.9
	_check("the teams are even", teams == [4, 4], str(teams))
	_check("everyone starts on their own half, facing the ball", is_right)
	var paints := [{}, {}]
	for there in _arena.game.players:
		paints[there.team][there.dummy.kart.team_paint] = true
	_check("their karts wear the color of the team", paints[0].size() == 1 and paints[1].size() == 1 and paints[0].keys()[0] != null and paints[0].keys() != paints[1].keys())
	_check("and are made for the dome", _arena.garage.any(func(stats: KartStats) -> bool: return stats.kick > 1.0))
	await _wait(1.0)
	_check("nobody moves before the whistle", _arena.ball.linear_velocity == Vector3.ZERO and _arena.player.kart.linear_velocity.length() < 0.6)
	await _until(func() -> bool: return _arena.game.is_on(), 5.0)
	_check("three minutes to play", absf(_arena.game.time_left - 180.0) < 0.1)
	_send_robots_home()


## So that the rest can be tested in peace.
func _send_robots_home() -> void:
	for there in _arena.game.players:
		var brain: Node = there.dummy.get_node_or_null("Brain")
		if brain:
			brain.process_mode = Node.PROCESS_MODE_DISABLED
			# Some have been knocked out of theirs.
			var kart := _arena.kart_of(there.dummy)
			kart.release_controls()
			kart.place_at(Vector3(27, 0.6, (there.slot - 4) * 4.0), 0.0)


func _test_jumping() -> void:
	var kart := _arena.player.kart
	_arena.ball.put(Vector3(-20, 1.8, 0))
	kart.place_at(Vector3(0, 0.6, 20), 0.0)
	await _wait(0.8)
	var highest := await _hop(kart, 0.0)
	_check("a hop going straight is a jump", highest > 1.0, "%.2f m" % highest)
	await _wait(0.5)
	highest = await _hop(kart, 1.0)
	_check("and so is one while steering", highest > 1.0, "%.2f m" % highest)
	# On the move, flat out, to either side.
	for side: float in [0.0, 1.0, -1.0]:
		kart.place_at(Vector3(0, 0.6, 24), 0.0)
		kart.linear_velocity = Vector3(0, 0, -16)
		kart.throttle = 1.0
		await _wait(0.3)
		var at := kart.global_position
		var speed := kart.linear_velocity
		highest = 0.0
		for i in 32:
			kart.drift_held = true
			kart.steer = side
			await physics_frame
			highest = maxf(highest, kart.global_position.y - at.y)
		kart.drift_held = false
		var straight := at + speed * 32.0 / 60.0
		var aside := (kart.global_position - straight).x * -1.0
		_check("jumping at speed, %s" % ["straight on", "to the left", "to the right"][int(side) if side >= 0.0 else 2], highest > 1.0 and (absf(aside) < 0.7 if side == 0.0 else aside * side > 1.0), "%.2f m up, %.2f m aside, %.0f m/s" % [highest, aside, speed.length()])
		kart.throttle = 0.0
		kart.steer = 0.0
		await _wait(0.8)
	kart.place_at(Vector3(0, 0.6, 20), 0.0)
	await _wait(1.0)
	kart.drift_held = true
	await _wait(0.12)
	kart.drift_held = false
	await _wait(0.1)
	var before := kart.linear_velocity
	kart.drift_held = true
	await _wait(0.05)
	kart.drift_held = false
	_check("a second one in the air lunges ahead", (kart.linear_velocity - before).dot(-kart.global_basis.z) > 5.0)
	await _wait(1.2)


func _hop(kart: Kart, steer: float) -> float:
	var from := kart.global_position.y
	var highest := 0.0
	kart.steer = steer
	kart.drift_held = true
	for i in 40:
		await physics_frame
		if i == 6:
			kart.drift_held = false
		highest = maxf(highest, kart.global_position.y - from)
	return highest


func _test_walls() -> void:
	var ball := _arena.ball
	var furthest := 0.0
	for i in 24:
		var way := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 24.0)
		ball.put(Vector3(way.x * 10.0, 3.0, way.z * 10.0 + 0.5))
		ball.linear_velocity = way * SoccerBall.FASTEST + Vector3.UP * (i % 4) * 5.0
		for j in 75:
			await physics_frame
			if not _arena.game.is_on():
				break
			furthest = maxf(furthest, ArenaShell.keep_inside(ball.global_position, SoccerBall.RADIUS).distance_to(ball.global_position))
		await _until(func() -> bool: return _arena.game.is_on(), 10.0)
		_send_robots_home()
	_check("the ball stays inside, however hard it hits a wall", furthest < 1.0, "%.2f m into it" % furthest)


func _test_goals() -> void:
	var game := _arena.game
	var ball := _arena.ball
	var mine := game.player_of(_arena.player)
	game.score.assign([0, 0])
	game.time_left = 100.0
	mine.goals = 0
	_drive_into_ball(ArenaShell.goal_side(mine.team))
	await _until(func() -> bool: return game.phase == SoccerMatch.Phase.GOAL, 4.0)
	_check("driving the ball into their goal scores", game.score[mine.team] == 1 and game.score[1 - mine.team] == 0, str(game.score))
	_check("for whoever hit it", mine.goals == 1 and game.scorer_id == mine.id and not game.was_own_goal, "%d goals, by %d, I am %d, own %s" % [mine.goals, game.scorer_id, mine.id, game.was_own_goal])
	_check("and the ball is gone", ball.is_out)
	await _until(func() -> bool: return game.phase == SoccerMatch.Phase.KICKOFF, 6.0)
	await _wait(0.2)
	_check("then it lies in the middle again", not ball.is_out and ball.global_position.slide(Vector3.UP).length() < 0.1)
	_check("and everyone is back in a kart", game.players.all(func(there: SoccerMatch.Player) -> bool: return there.dummy.kart != null))
	await _until(func() -> bool: return game.is_on(), 5.0)
	_send_robots_home()
	_drive_into_ball(-ArenaShell.goal_side(mine.team))
	await _until(func() -> bool: return game.phase == SoccerMatch.Phase.GOAL, 4.0)
	_check("one's own goal counts for the others", game.score[1 - mine.team] == 1 and game.was_own_goal and mine.goals == 1, "%s, by %d, own %s, my goals %d" % [game.score, game.scorer_id, game.was_own_goal, mine.goals])
	await _until(func() -> bool: return game.is_on(), 9.0)
	_send_robots_home()


## With the player's kart, from this end.
func _drive_into_ball(side: float) -> void:
	_arena.ball.put(Vector3(0, 1.8, -side * 30.0))
	var kart := _arena.player.kart
	kart.place_at(Vector3(0, 0.6, -side * 24.0), 0.0 if side > 0.0 else PI)
	kart.linear_velocity = Vector3(0, 0, -side * 20.0)
	# Or it looks like a crash.
	kart._last_velocity = kart.linear_velocity


func _test_kart_calls() -> void:
	var me := _arena.player
	me.go_limp(Vector3.UP * 3.0)
	await _until(func() -> bool: return me.state == Dummy.State.ON_FOOT, 8.0)
	me.kart = null
	_arena.kart_of(me).place_at(Vector3(-25, 0.6, -30), 0.0)
	_arena.press(me, PlayerInput.RESET)
	await _wait(1.0)
	var gap := _arena.kart_of(me).global_position.distance_to(me.global_position)
	_check("on foot, reset calls for the kart", gap < 5.0, "%.1f m" % gap)
	_arena.ball.put(me.global_position + Vector3(6, 1.8, 0))
	_arena.ball.linear_velocity = Vector3(-20, 0, 0)
	await _wait(0.6)
	_check("a fast ball bowls people over", me.state == Dummy.State.LIMP)
	await _until(func() -> bool: return me.state == Dummy.State.ON_FOOT, 8.0)


func _test_end() -> void:
	var game := _arena.game
	var over := [false]
	_arena.race_over.connect(func() -> void: over[0] = true)
	game.score.assign([1, 1])
	_arena.ball.put(Vector3(0, 10, 0))
	game.time_left = 0.05
	await _wait(0.3)
	_check("the whistle waits for a ball in the air", game.is_on() and not game.is_overtime)
	await _until(func() -> bool: return game.is_overtime, 5.0)
	_check("a draw goes to overtime", game.is_overtime and game.phase == SoccerMatch.Phase.KICKOFF)
	await _until(func() -> bool: return game.is_on(), 6.0)
	_send_robots_home()
	game.note_goal(0, Vector3(0, 2, -47))
	await _until(func() -> bool: return game.phase == SoccerMatch.Phase.RESULTS, 6.0)
	_check("where the next goal wins", game.phase == SoccerMatch.Phase.RESULTS and game.winner() == 0)
	await _until(func() -> bool: return over[0], 18.0)
	_check("and then it's on to the next map", over[0])


func _test_against_robots() -> void:
	_arena = load("res://soccer/soccer_arena.tscn").instantiate()
	_arena.rule = HouseRule.Kind.AGAINST_ROBOTS
	root.add_child(_arena)
	await _until(func() -> bool: return _arena.game.phase == SoccerMatch.Phase.KICKOFF, 5.0)
	var humans := _arena.game.players.filter(func(there: SoccerMatch.Player) -> bool: return there.id > 0)
	var other: Array = _arena.game.players.filter(func(there: SoccerMatch.Player) -> bool: return there.team != humans[0].team)
	_check("players can team up against the robots", other.size() == 4 and other.all(func(there: SoccerMatch.Player) -> bool: return there.id <= 0))
	_arena.free()


func _until(done: Callable, seconds: float) -> void:
	for i in int(seconds * 60.0):
		if done.call():
			return
		await physics_frame


func _wait(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await physics_frame


func _check(what: String, passed: bool, detail := "") -> void:
	if not passed:
		_failures += 1
	print("%s %s  %s" % ["ok  " if passed else "FAIL", what, detail])
