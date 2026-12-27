extends "res://tests/online_test.gd"
## Two copies of the game play soccer: the guest scores, and both see the same
## ball. Add "-- lag" for a poor connection.
## Run: godot --headless --path . -s tests/online_soccer_test.gd

var _link: Node


func _level() -> int:
	return Tracks.SOCCER


func _first_port() -> int:
	return 28040 + 200 * int(OS.get_environment("N"))


func _robots() -> int:
	return 0


func _initialize() -> void:
	_link = load("res://tests/test_link.gd").new()
	_link.name = "Link"
	root.add_child(_link)
	super()


func _host_plays(me: Node, guest: Node) -> void:
	var arena: SoccerArena = _game._level
	var game := arena.game
	await _until(func() -> bool: return game.is_on(), 15.0)
	_check("the match starts by itself", game.is_on())
	var them := game.player_of(guest)
	var mine := game.player_of(me)
	_check("they are on different teams", them.team != mine.team)
	# Out of the way.
	me.kart.place_at(Vector3(22, 0.6, 0), 0.0)
	_link.take_turn.rpc(1)
	await _until(func() -> bool: return arena.ball.linear_velocity.length() > 3.0, 8.0)
	_check("the guest hits the ball", them.touches > 0)
	await _until(func() -> bool: return _link.notes.has("shot"), 5.0)
	var worst: float = _link.notes.get("worst", INF)
	_check("which answers at once on the guest's side", _link.notes.get("delay", 99) <= 3, "%d steps" % _link.notes.get("delay", 99))
	_check("and hardly needs correcting", worst < (2.5 if _lag else 1.2), "%.2f m" % worst)
	arena.ball.put(Vector3(5, 1.8, 0))
	await _wait(1.5)
	var gap: float = arena.ball.global_position.distance_to(_link.notes.get("ball", Vector3.INF))
	_check("both see it in the same place", gap < 0.3, "%.2f m" % gap)
	var side := ArenaShell.goal_side(them.team)
	arena.ball.put(Vector3(0, 1.8, -side * 40.0))
	arena.ball.linear_velocity = Vector3(0, 0, -side * 20.0)
	await _until(func() -> bool: return game.phase == SoccerMatch.Phase.GOAL, 5.0)
	_check("the goal is the guest's", game.score[them.team] == 1 and them.goals == 1, str(game.score))
	await _wait(1.0)
	_check("and they see that", _link.notes.get("score") == game.score and _link.notes.get("is_out") and _link.notes.get("goals", 0) == 1, str(_link.notes.get("score")))
	await _until(func() -> bool: return game.is_on(), 12.0)
	await _wait(0.4)
	_check("the next kick-off reaches them as well", _link.notes.get("phase") == SoccerMatch.Phase.PLAYING and not _link.notes.get("is_out"))
	game.score.assign([2, 0])
	arena.ball.put(Vector3(0, 1.8, 0))
	game.time_left = 0.1
	await _until(func() -> bool: return game.phase == SoccerMatch.Phase.RESULTS, 5.0)
	await _wait(0.6)
	_check("and so does the end", _link.notes.get("phase") == SoccerMatch.Phase.RESULTS)
	await _until(func() -> bool: return _game.online.is_voting, 20.0)
	_check("then they vote for the next map", _game.online.is_voting)
	_game.back_to_menu()


func _guest_plays(me: Node, _host: Node, _sync: Node) -> void:
	var arena: SoccerArena = _game._level
	var ball := arena.ball
	_tell(arena)
	await _until(func() -> bool: return _link.turn == 1 and arena.game.is_on(), 20.0)
	Input.action_press("accelerate")
	await _until(func() -> bool: return me.kart and me.kart.global_position.distance_to(ball.global_position) < 3.6, 6.0)
	var steps := 0
	while ball.linear_velocity.length() < 3.0 and steps < 99:
		var is_touching: bool = me.kart.global_position.distance_to(ball.global_position) < 2.6
		await physics_frame
		steps += int(is_touching)
	Input.action_release("accelerate")
	Input.action_press("brake")
	var worst := 0.0
	for i in 40:
		await physics_frame
		worst = maxf(worst, ball._place_off.length())
	Input.action_release("brake")
	_link.report.rpc_id(1, {shot = true, delay = steps, worst = worst})
	while _game._level:
		await _wait(0.1)


func _tell(arena: SoccerArena) -> void:
	while is_instance_valid(arena) and _game.online.is_online():
		_link.report.rpc_id(1, {ball = arena.ball.global_position, score = arena.game.score, phase = arena.game.phase, is_out = arena.ball.is_out, goals = load("res://feats/feats.gd").counts.get("goals", 0)})
		await _wait(0.1)
