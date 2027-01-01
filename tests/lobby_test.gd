extends "res://tests/online_test.gd"
## The lobby: joining, seeing the host's choices, starting, and coming back for
## another go with points kept. Add "-- lag" for a poor connection.
## Run: godot --headless --path . -s tests/lobby_test.gd

const WAITING := 0
const COUNTDOWN := 1
const RESULTS := 3
const BIG_HEADS := 3

var _link: Node


func _first_port() -> int:
	return 24660


func _level() -> int:
	return 0


func _initialize() -> void:
	_link = load("res://tests/test_link.gd").new()
	_link.name = "Link"
	root.add_child(_link)
	super()


func _test_codes() -> void:
	pass


func _in_lobby() -> void:
	var menu: Node = _game.get_node("StartMenu")
	_check("the host sees both players", _shown_members() == 2 and menu.get_node("%StartRace").visible)
	_check("nothing starts by itself", _game._level == null)
	_check("they wait in the Break Room", _game._room != null and not menu.visible)
	await _until(func() -> bool: return _players().size() == 2, 10.0)
	_check("both are in the room", _players().size() == 2)
	var guest: Node = _dummy(_players().keys().max())
	var from: Vector3 = guest.global_position
	guest.item = 15
	await _until(func() -> bool: return _link.notes.get("item", 0) == 15, 5.0)
	_check("the guest sees the club in hand", _link.notes.get("item", 0) == 15)
	await _until(func() -> bool: return guest.global_position.distance_to(from) > 2.0, 8.0)
	_check("the guest walks about in it", guest.global_position.distance_to(from) > 2.0)
	_game._open_lobby_page()
	_check("Esc shows the race settings", menu.visible)
	menu.lobby_edited.emit(1, -2, 3)
	await _until(func() -> bool: return _link.notes.get("level", "") == Tracks.NAMES[_game.online.level], 5.0)
	_check("the guest sees what the host picks", _game.online.level != 0 and _link.notes.get("level", "") == Tracks.NAMES[_game.online.level] and _link.notes.robots == menu.get_node("%LobbyRobots").text and _link.notes.laps == str(Tracks.length_of(_game.online.level, 5)) and _link.notes.members == 2)
	load("res://menu/settings.gd").first_rule = BIG_HEADS
	menu.first_rule_picked.emit()
	_game._pick_map(Tracks.LAB)
	await _until(func() -> bool: return _link.notes.get("rule", "") == "Big heads", 5.0)
	_check("and the house rule for the first race", _link.notes.get("rule", "") == "Big heads", str(_link.notes.get("rule")))
	_check("but can't start or change it", not _link.notes.get("can_start", true))


func _host_plays(_me: Node, guest: Node) -> void:
	var race: Node = _game._level.get_node("Race")
	_check("the first race has the house rule", _game._level.rule == BIG_HEADS)
	_check("the race has the laps the host picked", race.laps == 5, "%d laps" % race.laps)
	await _until(func() -> bool: return race.phase == COUNTDOWN, 8.0)
	_check("the race starts once both are there", race.phase == COUNTDOWN and race.racers.any(func(racer: Object) -> bool: return racer.dummy == guest))
	race.points_so_far[1] = 12
	race._go_to(RESULTS)
	race.start_in(0.5)
	var online: Node = _game.online
	await _until(func() -> bool: return _link.notes.get("voting", false), 5.0)
	_check("after the results, everyone gets to vote", online.is_voting and _game._next.visible and _link.notes.get("voting", false))
	_check("the guest can't change the laps", not _link.notes.get("can_edit", true))
	# Only a few maps are on offer, and not the last one if there are others.
	_check("six maps to vote on, and the Break Room is one", online.choices.size() == 6 and online.choices.has(Tracks.BREAK_ROOM), str(online.choices))
	if Tracks.LAB not in online.choices:
		online.choices[0] = Tracks.LAB
		online._share_votes()
	online.vote(Tracks.STUNTS)
	_check("not for the Stunt Bowl", 1 not in online.votes)
	online.vote(Tracks.BREAK_ROOM)
	await _until(func() -> bool: return online.votes.size() == 2, 5.0)
	_check("the guest's vote counts", online.votes.values().has(Tracks.LAB), str(online.votes))
	online.vote(Tracks.LAB)
	var before: Node = _game._level
	await _until(func() -> bool: return _link.notes.get("game", 0) == 2 and _players().size() == 2, 12.0)
	_check("the map they want comes next, for both", online.game_number == 2 and not is_instance_valid(before) and _link.notes.get("game", 0) == 2 and _players().size() == 2 and not _game._next.visible)
	race = _game._level.get_node("Race")
	await _until(func() -> bool: return race.phase == COUNTDOWN, 8.0)
	_check("and it starts", race.phase == COUNTDOWN and race.racers.size() == online.robots + 2, "%d racers" % race.racers.size())
	_check("points go on", race.points_so_far.get(1, 0) == 12)
	race._go_to(RESULTS)
	race.start_in(0.5)
	await _until(func() -> bool: return online.is_voting, 5.0)
	online.vote_left = 0.2
	await _until(func() -> bool: return _game._level == null, 8.0)
	_check("with no votes, back to the Break Room", _game._level == null and _game._room != null and _shown_members() == 2 and _game.online.members.size() == 2)
	await _until(func() -> bool: return _link.notes.get("rounds", 0) == 1 and _link.notes.get("points", 0) == 12, 5.0)
	_check("the guest comes along, and sees the points", _link.notes.get("points", 0) == 12)
	_game.online.level = Tracks.STUNTS
	_game.get_node("StartMenu").start.emit()
	await _until(func() -> bool: return _game._level != null and _players().size() == 2, 10.0)
	_check("and everyone can play again", _players().size() == 2)
	if _players().size() == 2:
		var again: Node = _dummy(_players().keys().max())
		var from: Vector3 = again.global_position
		await _until(func() -> bool: return again.global_position.distance_to(from) > 3.0, 8.0)
		_check("the guest can still move about", again.global_position.distance_to(from) > 3.0)
		await _until(func() -> bool: return _link.notes.get("saw_host", false), 5.0)
		_check("and still sees the host", _link.notes.get("saw_host", false))
	_game.online.return_to_lobby()
	await _until(func() -> bool: return _game.online.members.size() == 1, 10.0)
	_check("a guest who leaves is gone from the lobby", _game.online.members.size() == 1 and _shown_members() == 1)
	_game.back_to_menu()


func _shown_members() -> int:
	return _game.get_node("StartMenu/%Members").get_children().filter(func(row: Node) -> bool: return row.visible).size()


func _be_guest() -> void:
	var menu: Node = _game.get_node("StartMenu")
	_game.online.port = _port + (1 if _lag else 0)
	menu.join.emit(load("res://online/join_code.gd").from_address("127.0.0.1"))
	var notes := {rounds = 0}
	var last := ""
	var was_playing := false
	for i in 60 * 60:
		await physics_frame
		notes.game = _game.online.game_number
		if _game._level:
			was_playing = true
			notes.voting = _game._next.visible
			if _game._next.visible:
				notes.can_edit = _game._next._steppers[0].visible
				if _game.online.game_number == 1:
					_game.online.vote(Tracks.LAB)
			if notes.rounds == 1 and _players().size() == 2:
				Input.action_press("move_forward")
				var host: Node = _dummy(1)
				notes.saw_host = host.state == 0 and host.global_position.length() < 200.0
		elif was_playing:
			was_playing = false
			notes.rounds += 1
			Input.action_release("move_forward")
			if notes.rounds == 2:
				await _wait(0.5)
				_game.back_to_menu()
				await _wait(0.5)
				return
		if _game._room and notes.rounds == 0:
			Input.action_press("steer_left")
			notes.item = _game._room.player.item
		elif notes.rounds == 0:
			Input.action_release("steer_left")
		if _game._level == null and menu.is_in_lobby():
			notes.level = menu.get_node("%LobbyLevel").text
			notes.laps = menu.get_node("%LobbyLaps").text
			notes.robots = menu.get_node("%LobbyRobots").text
			notes.members = _shown_members()
			notes.rule = menu._lobby_rule_name.text
			notes.can_start = menu.get_node("%StartRace").visible or menu.get_node("%NextLevel").visible
			notes.points = _game.online.points.get(1, 0)
		if str(notes) != last and multiplayer_is_up():
			last = str(notes)
			_link.report.rpc_id(1, notes)


func multiplayer_is_up() -> bool:
	return _game.online.is_online() and not _game.online.members.is_empty()
