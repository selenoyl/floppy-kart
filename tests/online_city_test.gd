extends "res://tests/online_test.gd"
## Two copies of the game fight over Wreckingham. What every battle has in
## common is in online_island_test.gd. Add "-- lag" for a poor connection.
## Run: godot --headless --path . -s tests/online_city_test.gd

var _link: Node


func _level() -> int:
	return Tracks.CITY


func _first_port() -> int:
	return 31440 + 200 * int(OS.get_environment("N"))


func _robots() -> int:
	return 4


func _initialize() -> void:
	_link = load("res://tests/test_link.gd").new()
	_link.name = "Link"
	root.add_child(_link)
	super()


func _host_plays(me: Node, guest: Node) -> void:
	var battle: CityBattle = _game._level
	var game := battle.game
	await _until(func() -> bool: return game.phase == FlagMatch.Phase.READY, 15.0)
	game.ask(0, FlagMatch.SHIP, true)
	await _until(func() -> bool: return game.is_on(), 8.0)
	_check("the battle starts once everyone has chosen", game.is_on())
	for player in game.players:
		if player.dummy.has_node("Brain"):
			player.dummy.get_node("Brain").process_mode = Node.PROCESS_MODE_DISABLED
	var them := game.player_of(guest)
	var mine := game.player_of(me)
	await _until(func() -> bool: return _link.notes.get("role", -1) == 2, 6.0)
	_check("the guest is out, at their own end of town", them.team != mine.team and them.role == 2 and guest.global_position.distance_to(battle.home_of(them.team)) < 25.0, str(guest.global_position))
	_check("where they think they are", guest.global_position.distance_to(_link.notes.get("place", Vector3.INF)) < 1.5, str(_link.notes.get("place")))
	var flight: Array = battle.shell.houses[0][2][0]
	guest.place_at(flight[1] + Vector3.UP * 0.05, 0.0)
	_link.take_turn.rpc(1)
	await _until(func() -> bool: return guest.global_position.distance_to(flight[2]) < 1.0, 8.0)
	await _wait(0.5)
	_check("they get up the stairs on both PCs", guest.global_position.y > flight[2].y - 0.4 and guest.global_position.distance_to(_link.notes.get("place", Vector3.INF)) < 1.5, "%s %s" % [guest.global_position, _link.notes.get("place")])
	me.place_at(flight[1] + Vector3.UP * 0.05, 0.0)
	battle._safe[me] = 0.0
	battle.hurt(guest, me, 2.0)
	await _wait(0.8)
	_check("who takes someone out from a floor above gets to hear it, with a ding", _link.notes.get("above", 0) == 1 and _link.notes.get("rang", false), "%s %s" % [_link.notes.get("above"), _link.notes.get("rang")])
	var post := game.posts[0]
	guest.place_at(post.at + Vector3(2.0, 0.2, 0.0), 0.0)
	await _until(func() -> bool: return post.holder == them.team, 14.0)
	await _wait(0.6)
	_check("a flag changes hands for both", post.holder == them.team and _link.notes.get("holder", 9) == them.team, str(_link.notes.get("holder")))
	game.ask(0, FlagMatch.SHIP, true)
	await _until(func() -> bool: return mine.back_in < 0.0, 15.0)
	game.tickets[mine.team] = 0
	for player in game.players:
		if player.team == mine.team:
			battle._safe[player.dummy] = 0.0
			battle.hurt(guest, player.dummy, 3.0)
	await _until(func() -> bool: return game.phase == FlagMatch.Phase.RESULTS, 10.0)
	await _wait(0.6)
	_check("the end comes for both, and the guest has won", _link.notes.get("phase") == FlagMatch.Phase.RESULTS and _link.notes.get("wins", 0) == 1, str(_link.notes))
	await _until(func() -> bool: return _game.online.is_voting, 25.0)
	_check("then they vote", _game.online.is_voting)
	_game.back_to_menu()


func _guest_plays(me: Node, _host: Node, _sync: Node) -> void:
	var battle: CityBattle = _game._level
	var feats: GDScript = load("res://feats/feats.gd")
	var rang := false
	while is_instance_valid(battle) and _game.online.is_online():
		var game := battle.game
		var mine := game.player_of(me)
		if mine and mine.back_in == 0.0 and game.phase != FlagMatch.Phase.WAITING:
			game.ask(2, FlagMatch.SHIP, true)
		# Up the stairs, and not any further.
		var gap: Vector3 = (battle.shell.houses[0][2][0][2] - me.global_position)
		if _link.turn == 1 and gap.slide(Vector3.UP).length() > 0.5 and gap.length() < 12.0 and gap.y > -0.3:
			battle.get_node("FollowCamera").yaw = atan2(-gap.x, -gap.z)
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		rang = rang or battle.crosshair._ding.playing
		if mine:
			_link.report.rpc_id(1, {rang = rang, role = mine.role, place = me.global_position, holder = game.posts[0].holder, phase = game.phase, above = feats.counts.get("floor_hits", 0), wins = feats.counts.get("city_wins", 0)})
		await _wait(0.05)
