extends "res://tests/online_test.gd"
## Two copies of the game hold Fort Scrap together. Add "-- lag" for a poor
## connection.
## Run: godot --headless --path . -s tests/online_fort_test.gd

var _link: Node


func _level() -> int:
	return Tracks.FORT


func _first_port() -> int:
	return 30240 + 200 * int(OS.get_environment("N"))


func _robots() -> int:
	return 2


func _initialize() -> void:
	_link = load("res://tests/test_link.gd").new()
	_link.name = "Link"
	root.add_child(_link)
	super()


func _host_plays(me: Node, guest: Node) -> void:
	var battle: HordeBattle = _game._level
	var fight := battle.fight
	var horde := battle.horde
	await _until(func() -> bool: return fight.phase == FlagMatch.Phase.READY, 15.0)
	fight.ask(0, FlagMatch.SHIP, true)
	await _until(func() -> bool: return fight.is_on(), 8.0)
	_check("the defense starts once everyone has chosen", fight.is_on())
	for player in fight.players:
		if player.dummy.has_node("Brain"):
			player.dummy.get_node("Brain").process_mode = Node.PROCESS_MODE_DISABLED
	var them := fight.player_of(guest)
	_check("all on the same side", fight.players.size() == 4 and fight.players.all(func(player: FlagMatch.Player) -> bool: return player.team == them.team))
	guest.place_at(Vector3(4.2, FortShell.BOX.y + 0.05, 15.2), PI)
	me.place_at(Vector3(-14.0, 0.05, -11.0), 0.0)
	for which in 3:
		fight.sentries[which] = false
	fight.rest = 999.0
	var walker := horde.add(Horde.Kind.GRUNT, Vector3(0, 0, 40.0))
	horde.add(Horde.Kind.GIANT, Vector3(2.0, 0, 55.0))
	horde.add(Horde.Kind.MECH, Vector3(-2.0, 0, 58.0))
	await _wait(1.5)
	_check("the guest sees all three where they are", _link.notes.get("horde", []).size() == 3 and _link.notes.horde[0][0] == Horde.Kind.GRUNT and walker.at.distance_to(_link.notes.horde[0][1]) < 1.2, str(_link.notes.get("horde")))
	horde.hurt(walker, 9.0, guest, Vector2(0, 1))
	await _wait(0.5)
	_check("the one the guest took out is gone for both, and counts", _link.notes.horde.size() == 2 and _link.notes.get("kills", 0) == 1 and _link.notes.get("scrap", 0) == fight.purse_of(guest) and fight.purse_of(guest) > 0, str(_link.notes))
	fight.purses[them.id] = 200
	guest.place_at(FortShell.SPARE_SHOP + Vector3(0, 0.05, 1.4), 0.0)
	await _wait(0.3)
	var spares: int = fight.tickets[0]
	await _press_interact()
	_check("the guest buys a spare body", fight.tickets[0] == spares + 1 and _link.notes.get("spares", 0) == spares + 1 and _link.notes.get("scrap", 0) == 200 - HordeMatch.SPARE_PRICE, str(_link.notes.get("scrap")))
	guest.place_at(FortShell.SENTRY_SPOTS[1] + Vector3(0, 0.05, 1.0), 0.0)
	await _wait(0.3)
	await _press_interact()
	_check("and a sentry, which stands on both PCs", fight.sentries[1] and _link.notes.get("sentries", []) == fight.sentries, str(_link.notes.get("sentries")))
	fight.purses[them.id] = 300
	var stood: Array = []
	for which: int in [Arsenal.Perk.ROCKETS, Arsenal.Perk.AMMO, Arsenal.Perk.SENTRIES]:
		guest.place_at(Bunker.spot_of(which) + Vector3.UP * 0.05, 0.0)
		await _wait(0.3)
		await _press_interact()
		stood.append(fight.perk_of(guest, which))
	_check("the guest shops in the bunker, and both know", stood == [1, 1, 1] and _link.notes.get("perks", []) == [1, 0, 0, 1, 0, 1] and _link.notes.get("rounds", 0) == Arsenal.magazine(guest.item, guest.kit) and battle.items.has(guest, Item.Kind.BAZOOKA), "%s %s %s" % [stood, _link.notes.get("perks"), _link.notes.get("rounds")])
	# The mech would shoot rockets at whoever stands at the gate.
	horde.clear()
	fight.boards[0] = 3.0
	guest.place_at(Vector3(0, 0.05, 13.4), 0.0)
	await _wait(0.3)
	await _press_interact()
	_check("the guest nails a board on", fight.boards[0] >= 4.0 and _link.notes.get("boards", [0])[0] == fight.boards[0], "%s %s" % [fight.boards, _link.notes.get("boards")])
	fight.crusher_in = 0.0
	guest.place_at(FortShell.LEVER + Vector3(0, 0.05, -1.2), 0.0)
	await _wait(0.3)
	await _press_interact()
	_check("and drops the crusher", fight.crusher_in > 0.0 and _link.notes.get("press", 0.0) > 30.0, str(_link.notes.get("press")))
	horde.clear()
	fight.oil = 42.0
	fight._send(6)
	await _wait(2.0)
	_check("the wave and the oil are the same", _link.notes.get("wave", 0) == 6 and absf(_link.notes.get("oil", 0.0) - 42.0) < 6.0, "%s %s" % [_link.notes.get("wave"), _link.notes.get("oil")])
	await _wait(6.0)
	_check("and so is the crowd", absi(_link.notes.horde.size() - horde.all.size()) <= 2, "%d and %d" % [_link.notes.horde.size(), horde.all.size()])
	fight.oil = 0.01
	guest.place_at(Vector3(12.0, 0.05, -11.0), 0.0)
	horde.clear()
	# Nobody gets that one in time.
	horde.add(Horde.Kind.GIANT, FortShell.TANK + Vector3(0, 0, 4.0)).health = 1000.0
	await _until(func() -> bool: return fight.phase == FlagMatch.Phase.RESULTS, 12.0)
	await _wait(0.6)
	_check("without oil it is over for both", _link.notes.get("phase") == FlagMatch.Phase.RESULTS and not _link.notes.get("won", true), str(_link.notes.get("phase")))
	await _until(func() -> bool: return _game.online.is_voting, 25.0)
	_check("then they vote", _game.online.is_voting)
	_game.back_to_menu()


func _press_interact() -> void:
	_link.take_turn.rpc(_link.turn + 1)
	await _wait(1.0)


func _guest_plays(me: Node, _host: Node, _sync: Node) -> void:
	var battle: HordeBattle = _game._level
	var done := 0
	while is_instance_valid(battle) and _game.online.is_online():
		var fight := battle.fight
		var mine := fight.player_of(me)
		if mine and mine.back_in == 0.0 and fight.phase != FlagMatch.Phase.WAITING:
			fight.ask(0, FlagMatch.SHIP, true)
		if _link.turn > done:
			done = _link.turn
			_press("interact")
		if mine:
			var crowd := battle.horde.all.duplicate()
			_link.report.rpc_id(1, {horde = crowd.map(func(one: Object) -> Array: return [one.kind, one.at]), kills = mine.hits, scrap = fight.purse_of(me), perks = range(6).map(func(which: int) -> int: return fight.perk_of(me, which)), rounds = Arsenal.magazine(me.item, me.kit), spares = fight.tickets[0], sentries = fight.sentries.duplicate(), boards = fight.boards.duplicate(),
					press = fight.crusher_in, wave = fight.wave, oil = fight.oil, phase = fight.phase, won = fight.has_won})
		await _wait(0.1)
