extends "res://tests/lobby_test.gd"
## A house rule picked by vote and a Grand Prix, seen by two PCs. The guest
## leaves halfway through, and comes back.
## Run: godot --headless --path . -s tests/online_cup_test.gd

const ICE := 2


func _first_port() -> int:
	return 24760


func _robots() -> int:
	return 3


func _in_lobby() -> void:
	await _until(func() -> bool: return _players().size() == 2, 10.0)


func _host_plays(_me: Node, _guest: Node) -> void:
	var online: Node = _game.online
	load("res://feats/feats.gd").counts = {"races": 5.0, "golf_races": 1.0, "west_races": 1.0}
	var race: Node = _game._level.get_node("Race")
	await _until(func() -> bool: return race.phase == COUNTDOWN, 10.0)
	race._go_to(RESULTS)
	race.start_in(0.3)
	await _until(func() -> bool: return online.is_voting, 5.0)
	online.offers = {0: ICE}
	online.choices.assign([0, 1, 2, 3, 4, Tracks.BREAK_ROOM])
	online._share_votes()
	await _until(func() -> bool: return "Black ice" in _link.notes.get("badge", ""), 5.0)
	_check("the guest sees the rule on the card", "Black ice" in _link.notes.get("badge", ""), str(_link.notes.get("badge", "")))
	online.vote(0)
	online.vote_left = 0.2
	await _until(func() -> bool: return _link.notes.get("rule", 0) == ICE and _players().size() == 2, 15.0)
	_check("the map they vote for brings its rule, on both PCs", online.rule == ICE and _game._level.rule == ICE and _link.notes.get("rule", 0) == ICE and _link.notes.get("grip", 1.0) < 0.5, str(_link.notes))
	online.return_to_lobby()
	await _until(func() -> bool: return _link.notes.get("in_room", false) and _game._room != null, 10.0)
	_check("without a cup there is no podium", _game._podium == null and _link.notes.get("in_room", false))
	online.start_cup()
	await _until(func() -> bool: return _game._level != null and _players().size() == 2, 15.0)
	await _end_race(1, 0)
	_check("both see the same standings", _game._standings.visible and _link.notes.get("standings", "") == _score(online.cup) and online.cup.standings.size() == 5, "%s, %s" % [_link.notes.get("standings", ""), _score(online.cup)])
	_check("the guest saw its own hardest hit again, until the standings came", _link.notes.get("saw_replay", false) and not _link.notes.get("replay", true))
	_check("only the host can go on", not _link.notes.get("can_go_on", true))
	_game._standings.go_on.emit()
	await _until(func() -> bool: return online.game_number == 4 and _players().size() == 2 and _link.notes.get("game", 0) == 4, 15.0)
	_check("the next race starts for both", _players().size() == 2 and not _game._standings.visible and online.cup.done == 1)
	await _until(func() -> bool: return online.members.size() == 1, 10.0)
	_check("the cup goes on without a guest who left", online.members.size() == 1 and online.cup != null and _game._level != null)
	await _until(func() -> bool: return _players().size() == 2, 20.0)
	await _end_race(1, 1)
	_check("a guest who joins later sees the standings too, and starts from nothing", _link.notes.get("standings", "") == _score(online.cup) and online.cup.done == 2, "%s, %s" % [_link.notes.get("standings", ""), _score(online.cup)])
	online.cup.done = 3
	_game._standings.go_on.emit()
	await _until(func() -> bool: return online.game_number == 5 and _players().size() == 2, 15.0)
	await _end_race(1, 2)
	await _until(func() -> bool: return _game._podium != null and _link.notes.get("podium", 0) == 3, 10.0)
	_check("both see the podium at the end", _game._podium != null and _link.notes.get("podium", 0) == 3)
	_check("the host won, and only the host", load("res://cup/trophies.gd").won == 1 and _link.notes.get("trophies", 1) == 0)
	_game._podium.closed.emit()
	await _until(func() -> bool: return _game._room != null and _link.notes.get("in_room", false) and _players().size() == 2, 25.0)
	_check("then everyone is back in the Break Room", _game._room != null and _players().size() == 2 and online.cup == null)
	_game.back_to_menu()


## The host wins, the guest is second.
func _end_race(first: int, race_number: int) -> void:
	var race: Node = _game._level.get_node("Race")
	await _until(func() -> bool: return race.phase == COUNTDOWN, 20.0)
	race.skip_ahead()
	await _until(func() -> bool: return race.phase == 2, 8.0)
	await _wait(0.5)
	if race_number == 0:
		# Something for the guest's replay.
		_dummy(_players().keys().max()).go_limp(Vector3(5, 14, 0))
		await _wait(2.5)
	for racer: Object in race.racers:
		racer.finished_at = 1.0 if racer.id == first else 2.0 if racer.id > 0 else 3.0 + racer.slot
	await _until(func() -> bool: return race.phase == RESULTS, 5.0)
	race.start_in(4.0 if race_number == 0 else 1.0)
	await _until(func() -> bool: return _game._level == null or _game._standings.visible, 9.0)
	await _wait(1.0)


func _score(cup: Object) -> String:
	return "" if cup == null else str(cup.standings.map(func(entry: Object) -> Array: return [entry.slot, entry.points]))


func _be_guest() -> void:
	var menu: Node = _game.get_node("StartMenu")
	_game.online.port = _port
	var has_left := false
	var has_seen_podium := false
	var last := ""
	var has_seen_replay := false
	load("res://replay/recorder.gd").is_wanted = true
	menu.join.emit(load("res://online/join_code.gd").from_address("127.0.0.1"))
	for i in 60 * 200:
		await physics_frame
		has_seen_podium = has_seen_podium or _game._podium != null
		if has_seen_podium and not multiplayer_is_up():
			break
		var notes := {game = _game.online.game_number, in_room = _game._room != null, podium = _game._podium._dummies.size() if _game._podium else 0,
			trophies = load("res://cup/trophies.gd").won, rule = 0}
		if _game._level:
			notes.rule = _game._level.rule
			notes.grip = _game._level.get_node("Karts/Kart0").grip_share
			var badge: Label = _game._next._cards[0].get_node("Rule")
			notes.badge = badge.text if _game._next.visible and badge.visible else ""
			notes.replay = _game._level.has_node("Replay")
			has_seen_replay = has_seen_replay or notes.replay
			notes.saw_replay = has_seen_replay
			if _game._standings.visible:
				notes.standings = _score(_game.online.cup)
				notes.can_go_on = _game._standings._next.visible
		if notes.game == 4 and not has_left and _players().size() == 2:
			has_left = true
			await _wait(1.0)
			_game.back_to_menu()
			await _wait(1.0)
			menu.join.emit(load("res://online/join_code.gd").from_address("127.0.0.1"))
		if str(notes) != last and multiplayer_is_up():
			last = str(notes)
			_link.report.rpc_id(1, notes)
