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
	if OS.get_environment("ONLY") != "watch":
		await _rules(player, game)
	await _watch(game)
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
		player.follows_aim = true
		player.swing_held = true
		for i in 150:
			player.aim = (pair[0].dummy.torso.global_position + Vector3.UP * 0.2 - Aiming.eye(player)).normalized()
			await physics_frame
			if pair[0].back_in >= 0.0:
				break
		player.swing_held = false
		_check("shooting a %s %s" % ["foe" if pair[1] else "friend", "takes them out" if pair[1] else "does nothing"], pair[0].back_in >= 0.0 == pair[1], "%d hits" % me.hits)
	_check("which costs a life", game.lives[foe.team] == game.lives[me.team] - 1, str(game.lives))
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
	var lives: int = game.lives[me.team]
	player.place_at(Vector3(80, 0.5, 0), 0.0)
	await _seconds(1.5)
	_check("the sea takes a life", game.lives[me.team] == lives - 1 and me.back_in >= 0.0)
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


## Robots only, for a few minutes.
func _watch(game: Node) -> void:
	var player: Node = _battle.player
	_battle._add_brain(player)
	var seconds := int(OS.get_environment("SECONDS")) if OS.get_environment("SECONDS") else 150
	game.lives.assign([90, 90])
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
	print("  %d s: score %s, lives %s, hits %d, losses %d, captures %d, seconds driven %d, %.1f ms a step" % [seconds, game.score, game.lives, hits, losses, captures, drives, (Time.get_ticks_msec() - started) / (seconds * 60.0)])
	_check("robots fight", hits > 10, str(hits))
	_check("and go for the flags", captures > 0, str(captures))
	_check("nobody stands still for long", worst < 20, "%d s" % worst)


func _seconds(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await physics_frame


func _check(what: String, ok: bool, more := "") -> void:
	print("  %s %s  %s" % ["ok  " if ok else "FAIL", what, more])
	_failures += int(not ok)
