extends SceneTree
## A Grand Prix alone: four races, points that add up, and a trophy.
## Run: godot --headless --fixed-fps 60 --path . -s tests/cup_test.gd

const RACING := 2
const RESULTS := 3

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var cups: GDScript = load("res://cup/cup.gd")
	var tracks: GDScript = load("res://menu/tracks.gd")
	var feats: GDScript = load("res://feats/feats.gd")
	var trophies: GDScript = load("res://cup/trophies.gd")
	var settings: GDScript = load("res://menu/settings.gd")
	settings.keeps_changes = false
	settings.robots = 1
	var good := true
	for i in 100:
		var drawn: Object = cups.draw([0, 1, 2, 3, 4, 9])
		var seen := {}
		for which: int in drawn.maps:
			seen[which] = true
		good = good and seen.size() == 4 and Tracks.STUNTS not in seen and drawn.rules.count(0) >= 1
		var again: Object = cups.unpack(drawn.pack())
		good = good and again.maps == drawn.maps and again.rules == drawn.rules
	_check("four different races, one plain at least, and they survive the trip", good)
	_check("one open map is enough", str(cups.draw([0]).maps) == "[0, 0, 0, 0]")
	_check("nobody to share with is no cup", cups.unpack(PackedInt64Array()) == null)

	var game: Node = load("res://menu/game.tscn").instantiate()
	root.add_child(game)
	await _wait(5)
	feats.counts = {"races": 9.0}
	game._menu.cup_picked.emit()
	await _wait(10)
	var cup: Object = game._cup
	_check("it starts at once, with enough racers", game._level != null and game._level.cup == cup and settings.robots >= 3)
	for round_number in 4:
		var level: Node = game._level
		var race: Node = level.get_node("Race")
		_check("race %d is on the right map with its rule" % (round_number + 1), level.scene_file_path == tracks.scene_of(cup.maps[round_number]) and level.rule == cup.rules[round_number])
		level._start_race()
		race._go_to(RACING)
		race.racer_for(level.player).finished_at = 1.0
		await _wait(5)
		race._finish()
		var me: Object = race.racer_for(level.player)
		_check("winning again gives %d points" % (15 * (round_number + 1)), me.points == 15 * (round_number + 1), str(me.points))
		await _wait(2)
		level._go_on()
		await _wait(5)
		if round_number < 3:
			_check("then the standings, me first", game._standings.visible and not game._next.visible and cup.standings.size() == settings.robots + 1 and cup.place_of(1) == 1)
			game._standings.go_on.emit()
			await _wait(10)
			_check("and they go away", not game._standings.visible)
	_check("the podium comes last, with three on it", game._podium != null and game._podium._dummies.size() == 3 and game._level == null)
	_check("and a trophy", trophies.won == 1)
	await _wait(120)
	_check("the winner stays up there", game._podium._dummies[0].global_position.y > 1.2, str(game._podium._dummies[0].global_position))
	game._podium.closed.emit()
	await _wait(20)
	_check("then it's the Break Room, trophy on the shelf", game._podium == null and game._level != null and game._level.scene_file_path == tracks.scene_of(tracks.BREAK_ROOM)
			and game._level.find_children("*", "Node3D", false, false).any(func(node: Node) -> bool: return node.get_script() == load("res://cup/trophy_shelf.gd") and node.get_children().any(func(thing: Node) -> bool: return thing.get_script() == load("res://cup/trophy.gd"))))
	print("%d failure(s)" % _failures)
	quit(1 if _failures else 0)


func _check(what: String, is_good: bool, detail := "") -> void:
	_failures += int(not is_good)
	print("  %s %s%s" % ["ok  " if is_good else "FAIL", what, "  (%s)" % detail if detail else ""])


func _wait(steps: int) -> void:
	for i in steps:
		await physics_frame
