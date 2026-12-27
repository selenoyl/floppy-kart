extends "res://tests/online_test.gd"
## Two copies of the game fight over the flags on Crash Island. Add "-- lag" for
## a poor connection.
## Run: godot --headless --path . -s tests/online_island_test.gd

var _link: Node


func _level() -> int:
	return Tracks.ISLAND


func _first_port() -> int:
	return 29040 + 200 * int(OS.get_environment("N"))


func _robots() -> int:
	return 4


func _initialize() -> void:
	_link = load("res://tests/test_link.gd").new()
	_link.name = "Link"
	root.add_child(_link)
	super()


func _host_plays(me: Node, guest: Node) -> void:
	var battle: IslandBattle = _game._level
	var game := battle.game
	await _until(func() -> bool: return game.is_on(), 20.0)
	_check("the battle starts by itself", game.is_on())
	for player in game.players:
		if player.dummy.has_node("Brain"):
			player.dummy.get_node("Brain").process_mode = Node.PROCESS_MODE_DISABLED
	var them := game.player_of(guest)
	var mine := game.player_of(me)
	_check("they are on different teams, with even numbers", them.team != mine.team and game.players.size() == 6)
	await _wait(1.0)
	_check("the guest sees the same", _link.notes.get("team", -1) == them.team and _link.notes.get("count", 0) == 6 and _link.notes.get("tickets") == game.tickets, str(_link.notes))
	# A dropped gun keeps what is left in it, for whoever finds it.
	battle.items._add_thing(Item.Kind.BAZOOKA, guest.global_position + Vector3.UP, true).ammo = 2
	guest.item = Item.Kind.NONE
	await _until(func() -> bool: return _link.notes.get("item", 0) == Item.Kind.BAZOOKA, 4.0)
	await _wait(0.4)
	_check("a gun someone left has as many shots as before, on the guest's screen too", _link.notes.get("ammo", 0) == 2, str(_link.notes.get("ammo", 0)))
	guest.place_at(IslandShell.stand_of(mine.team) + Vector3(0.6, 0.2, 0.0), 0.0)
	await _until(func() -> bool: return game.carries(them), 4.0)
	await _wait(0.6)
	_check("the guest takes the flag, and knows", game.carries(them) and _link.notes.get("carries", false))
	guest.place_at(IslandShell.stand_of(them.team) + Vector3(0.6, 0.2, 0.0), 0.0)
	await _until(func() -> bool: return game.score[them.team] == 1, 4.0)
	await _wait(0.6)
	_check("and brings it home", game.score[them.team] == 1 and _link.notes.get("score") == game.score and _link.notes.get("captures", 0) >= 1, str(_link.notes.get("score")))
	var before: int = game.tickets[them.team]
	guest.place_at(Vector3(0, 0.0, 190), 0.0)
	await _until(func() -> bool: return game.tickets[them.team] < before, 8.0)
	await _wait(0.6)
	_check("losing the guest at sea takes a ticket on both PCs", game.tickets[them.team] == before - 1 and _link.notes.get("tickets") == game.tickets, str(_link.notes.get("tickets")))
	await _until(func() -> bool: return guest.state == Dummy.State.ON_FOOT and guest.global_position.distance_to(IslandShell.stand_of(them.team)) < 30.0, 9.0)
	await _wait(0.6)
	_check("and they come back at their base", guest.global_position.distance_to(_link.notes.get("place", Vector3.INF)) < 2.0, str(_link.notes.get("place")))
	game.score[mine.team] = 2
	game.time_left = 0.1
	await _until(func() -> bool: return game.phase == FlagMatch.Phase.RESULTS, 5.0)
	await _wait(0.6)
	_check("the end comes for both", _link.notes.get("phase") == FlagMatch.Phase.RESULTS)
	await _until(func() -> bool: return _game.online.is_voting, 25.0)
	await _wait(0.6)
	_check("then they vote, on the same six maps", _game.online.is_voting and _game.online.choices.size() == 6 and _link.notes.get("choices") == _game.online.choices, str(_link.notes.get("choices")))
	_game.back_to_menu()


func _guest_plays(me: Node, _host: Node, _sync: Node) -> void:
	var battle: IslandBattle = _game._level
	while is_instance_valid(battle) and _game.online.is_online():
		var game := battle.game
		var mine := game.player_of(me)
		if mine:
			_link.report.rpc_id(1, {team = mine.team, count = game.players.size(), tickets = game.tickets, item = me.item, ammo = battle.items.my_ammo,
					carries = game.carries(mine), score = game.score, captures = load("res://feats/feats.gd").counts.get("flag_captures", 0),
					place = me.global_position, phase = game.phase, choices = _game.online.choices})
		await _wait(0.1)
