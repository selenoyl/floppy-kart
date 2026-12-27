extends SceneTree
## A battle on Crash Island with robots, and the rules one at a time.
## Run: godot --headless --fixed-fps 60 --path . -s tests/island_test.gd

var _failures := 0
var _battle: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://menu/settings.gd").robots = 9
	_battle = load("res://island/island_battle.tscn").instantiate()
	root.add_child(_battle)
	var player: Node = _battle.player
	player.get_node("PlayerInput").process_mode = Node.PROCESS_MODE_DISABLED
	var game: Node = _battle.game
	await _seconds(1.5)
	_check("teams are even", game.players.size() == 10 and game.players.filter(func(there: Object) -> bool: return there.team == 0).size() == 5, str(game.players.size()))
	await _seconds(4.5)
	_check("the battle starts", game.is_on())
	_check("everyone has a rifle", game.players.all(func(there: Object) -> bool: return there.dummy.item == Item.Kind.RIFLE))
	if OS.get_environment("ONLY") not in ["watch", "guns"]:
		await _rules(player, game)
	if OS.get_environment("ONLY") not in ["rules", "guns"]:
		await _watch(game)
	if OS.get_environment("ONLY") != "watch" and game.phase == 2:
		await _guns_and_tickets(player, game)
	print("%d failure(s)" % _failures)
	quit(_failures)


## Friends, foes, the sea, spare rifles and the flag, with the robots standing by.
func _rules(player: Node, game: Node) -> void:
	for there: Object in game.players:
		var brain: Node = there.dummy.get_node_or_null("Brain")
		if brain:
			brain.process_mode = Node.PROCESS_MODE_DISABLED
			there.dummy.move_input = Vector3.ZERO
			there.dummy.swing_held = false
	await _seconds(3.0)
	var me: Object = game.player_of(player)
	var mate: Object = game.players.filter(func(there: Object) -> bool: return there.team == me.team and there != me)[0]
	var foe: Object = game.players.filter(func(there: Object) -> bool: return there.team != me.team)[0]
	for pair: Array in [[mate, false], [foe, true]]:
		for there: Object in game.players:
			if there not in [me, pair[0]]:
				there.dummy.place_at(IslandGround.on(-43 + there.slot, 2, 0.1), 0.0)
		player.place_at(IslandGround.on(0, 98 * _battle.shell.side_of(me.team), 0.1), 0.0)
		pair[0].dummy.place_at(IslandGround.on(9, 98 * _battle.shell.side_of(me.team), 0.1), 0.0)
		await _seconds(0.8)
		_battle.items.fill(player)
		player.follows_aim = true
		player.swing_held = true
		for i in 150:
			player.aim = (pair[0].dummy.torso.global_position + Vector3.UP * 0.2 - Aiming.eye(player)).normalized()
			await physics_frame
			if pair[0].back_in >= 0.0:
				break
		player.swing_held = false
		_check("shooting a %s %s" % ["foe" if pair[1] else "friend", "takes them out" if pair[1] else "does nothing"], pair[0].back_in >= 0.0 == pair[1], "%d hits" % me.hits)
	_check("which costs a ticket", game.tickets[foe.team] == game.tickets[me.team] - 1, str(game.tickets))
	await _seconds(4.5)
	_check("they come back at their base", foe.back_in < 0.0 and foe.dummy.global_position.distance_to(_battle.shell.stand_of(foe.team)) < 16.0)
	player.item = Item.Kind.NONE
	await _seconds(2.0)
	_check("a spare rifle turns up", player.item == Item.Kind.RIFLE)
	player.place_at(_battle.shell.stand_of(foe.team) + Vector3.UP * 0.1, 0.0)
	await _seconds(0.2)
	_check("the flag can be taken", game.carries(me))
	player.place_at(_battle.shell.stand_of(me.team) + Vector3.UP * 0.1, 0.0)
	await _seconds(0.3)
	_check("and brought home for a point", game.score[me.team] == 1 and me.captures == 1, str(game.score))
	player.place_at(_battle.shell.stand_of(foe.team) + Vector3.UP * 0.1, 0.0)
	await _seconds(0.2)
	player.place_at(IslandGround.on(30, 30, 0.1), 0.0)
	await _seconds(0.2)
	player.go_limp(Vector3.UP)
	await _seconds(0.3)
	var flag: Object = game.flags[foe.team]
	_check("falling over drops it", flag.carrier == null and flag.place == 2)
	foe.dummy.place_at(flag.at + Vector3.UP * 0.1, 0.0)
	await _seconds(0.3)
	_check("and they can bring it back", flag.place == 0)
	await _seconds(3.0)
	var tickets: int = game.tickets[me.team]
	player.place_at(Vector3(80, 0.5, 0), 0.0)
	await _seconds(1.5)
	_check("the sea takes a ticket", game.tickets[me.team] == tickets - 1 and me.back_in >= 0.0)
	await _seconds(4.0)
	var things: int = _battle.items._things.filter(func(thing: Object) -> bool: return thing.kind == Item.Kind.RIFLE).size()
	_check("no rifles lying about", things == 0, str(things))
	player.place_at(_battle.shell.radio_at + Vector3.UP * 0.1, 0.0)
	_battle.raid.reload = 0.0
	await _seconds(0.3)
	_battle.press(player, 4)
	_check("the radio calls in planes", _battle.raid._left > 0.0)
	var barrels := get_nodes_in_group("props").filter(func(prop: Node) -> bool: return prop.has_method("go_off"))
	barrels[0].go_off(player)
	await _seconds(0.3)
	_check("barrels blow up", barrels[0].global_position.y < -20.0, str(barrels.size()))
	for i in 10:
		await _seconds(1.0)
	for there: Object in game.players:
		var brain: Node = there.dummy.get_node_or_null("Brain")
		if brain:
			brain.process_mode = Node.PROCESS_MODE_INHERIT


## Magazines, and what happens without tickets.
func _guns_and_tickets(player: Node, game: Node) -> void:
	var me: Object = game.player_of(player)
	var items: Node = _battle.items
	for there: Object in game.players:
		var brain: Node = there.dummy.get_node_or_null("Brain")
		if brain:
			brain.process_mode = Node.PROCESS_MODE_DISABLED
		there.dummy.move_input = Vector3.ZERO
		there.dummy.swing_held = false
		there.dummy.place_at(IslandGround.on(-20 + there.slot * 3, 30, 0.1), 0.0)
	_battle.raid._left = 0.0
	player.item = Item.Kind.NONE
	await _seconds(0.1)
	player.item = Item.Kind.RIFLE
	items.fill(player)
	player.swing_held = true
	await _seconds(1.0)
	player.swing_held = false
	await _seconds(0.1)
	_check("shooting empties the magazine", items.my_loaded < 25 and items.my_ammo - items.my_loaded == 120, "%d of %d" % [items.my_loaded, items.my_ammo])
	_battle.press(player, 16)
	await _seconds(0.3)
	_check("R reloads, and no shooting then", player.is_loading)
	await _seconds(2.0)
	_check("which fills it up", items.my_loaded == 30 and not player.is_loading, "%d of %d" % [items.my_loaded, items.my_ammo])
	player.swing_held = true
	await _seconds(4.2)
	_check("an empty one is replaced by itself", player.is_loading, str(items.my_loaded))
	player.swing_held = false
	player.is_loading = false
	var humvee: Object = _battle._karts.filter(func(kart: Object) -> bool: return kart.stats.gun == 1 and kart.driver == null)[0] if KartStats.Gun.keys().size() > 1 else null
	player.place_at(humvee.global_position + Vector3(2.4, 0.3, 0), 0.0)
	await _seconds(0.3)
	player.interact()
	await _seconds(2.0)
	player.swing_held = true
	await _seconds(3.0)
	_check("the humvee's gun gets hot", player.kart == humvee and items.my_heat > 0.4 and not items.is_my_gun_over, str(items.my_heat))
	await _seconds(2.2)
	_check("then too hot", items.is_my_gun_over, str(items.my_heat))
	player.swing_held = false
	await _seconds(2.9)
	_check("and cools down again", not items.is_my_gun_over and items.my_heat == 0.0, str(items.my_heat))
	player.interact()
	await _seconds(1.5)
	for thing: Array in _battle.shell.blocked:
		var gap: float = IslandGround.road_gap(thing[0].x, thing[0].y) - minf(thing[1].x, thing[1].y)
		if absf(thing[0].y) < IslandGround.BASE_AT - 4.0 and gap < 3.4:
			_check("the roads are clear", false, "%s in the way" % thing[0])
	game.tickets[me.team] = 1
	player.go_limp(Vector3.UP)
	player.come_apart()
	await _seconds(0.3)
	_check("the last ticket brings one back", game.tickets[me.team] == 0 and not me.is_gone() and game.phase == 2, "%d tickets, back in %.1f, phase %d, state %d, pieces %s" % [game.tickets[me.team], me.back_in, game.phase, player.state, player.is_in_pieces])
	await _seconds(4.5)
	_check("who fights on", me.back_in < 0.0 and game.phase == 2)
	player.go_limp(Vector3.UP)
	player.come_apart()
	await _seconds(0.3)
	_check("then it is over for them, but not for the team", me.is_gone() and game.phase == 2 and _battle.watched() != null and _battle.watched().team == me.team)
	for there: Object in game.players:
		if there.team == me.team and there != me:
			there.dummy.go_limp(Vector3.UP)
			there.dummy.come_apart()
	await _seconds(0.3)
	_check("with nobody left standing, the others win", game.phase == 3 and game.winner() == 1 - me.team)


## Robots only, for a few minutes.
func _watch(game: Node) -> void:
	var player: Node = _battle.player
	_battle._add_brain(player)
	var seconds := int(OS.get_environment("SECONDS")) if OS.get_environment("SECONDS") else 150
	game.tickets.assign([90, 90])
	var before: Array = game.score.duplicate()
	var far := {}
	var drives := 0
	var stuck := {}
	var worst := 0
	var last := {}
	var started := Time.get_ticks_msec()
	for i in seconds:
		await _seconds(1.0)
		if game.phase != 2:
			break
		for there: Object in game.players:
			var at: Vector3 = there.dummy.global_position
			if not at.is_finite():
				_check("nobody flies off", false)
			drives += int(there.dummy.state == 2)
			var still: bool = there.back_in < 0.0 and at.distance_to(last.get(there, Vector3.INF)) < 0.25
			stuck[there] = stuck.get(there, 0) + 1 if still else 0
			if stuck[there] > worst:
				worst = stuck[there]
				if worst > 10:
					print("  still for %d s: %s at %s state %d" % [worst, there.dummy.name, at, there.dummy.state])
			last[there] = at
	var hits := 0
	var losses := 0
	var captures := 0
	for there: Object in game.players:
		hits += there.hits
		losses += there.losses
		captures += there.captures
	print("  %d s: score %s, tickets %s, hits %d, losses %d, captures %d, seconds driven %d, %.1f ms a step" % [seconds, game.score, game.tickets, hits, losses, captures, drives, (Time.get_ticks_msec() - started) / (seconds * 60.0)])
	_check("robots fight", hits > 10, str(hits))
	_check("and go for the flags", captures > 0, str(captures))
	_check("nobody stands still for long", worst < 20, "%d s" % worst)


func _seconds(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await physics_frame


func _check(what: String, ok: bool, more := "") -> void:
	print("  %s %s  %s" % ["ok  " if ok else "FAIL", what, more])
	_failures += int(not ok)
