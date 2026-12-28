extends "res://tests/online_test.gd"
## Two copies of the game at the roller rink: the guest's stunts and knockouts
## count, both see the same clock, and the mirror ball rolls for both.
## Run: godot --headless --path . -s tests/online_rink_test.gd

var _link: Node


func _level() -> int:
	return Tracks.RINK


func _uses_grey_box() -> bool:
	return false


func _first_port() -> int:
	return 28860 + 200 * int(OS.get_environment("N"))


func _robots() -> int:
	return 4


func _initialize() -> void:
	_link = load("res://tests/test_link.gd").new()
	_link.name = "Link"
	root.add_child(_link)
	super()


func _host_plays(me: Node, guest: Node) -> void:
	var rink: Node = _game._level
	_check("everyone sits in a kart", me.kart != null and guest.kart != null and me.kart != guest.kart)
	for i in 600:
		if rink.game.is_on():
			break
		await _wait(0.05)
	_check("the match starts with everybody in it", rink.game.is_on() and rink.game.players.size() == 6, str(rink.game.players.size()))
	var row: RefCounted = rink.game.player_of(guest)
	for i in 200:
		if row.points >= 700:
			break
		await _wait(0.05)
	_check("the guest's combo reaches the host", row.points >= 700, str(row.points))
	rink.game.note_hit(guest, me)
	load("res://levels/malfunction.gd").start(rink)
	await _wait(6.0)


func _guest_plays(me: Node, _host: Node, _sync: Node) -> void:
	var rink: Node = _game._level
	for i in 600:
		if rink.game.is_on():
			break
		await _wait(0.05)
	_check("the guest sees the match start", rink.game.is_on())
	rink.score.add("Test", 700.0)
	var mine: RefCounted
	var lowest := INF
	for i in 160:
		mine = rink.game.player_of(me)
		lowest = minf(lowest, rink.ball.global_position.y)
		if mine and mine.hits > 0 and lowest < 5.0:
			break
		await _wait(0.05)
	_check("points and knockouts come back", mine != null and mine.points >= 1100 and mine.hits > 0, "%d points" % (mine.points if mine else -1))
	_check("the clock runs for the guest", rink.game.time_left > 1.0 and rink.game.time_left < 600.0)
	_check("the mirror ball comes down there too", lowest < 5.0, "%.1f" % lowest)
