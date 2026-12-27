extends SceneTree
## Eight AI racers go round a map with a house rule, to see which rules a map can
## have. The numbers after "--" are the map, as in Tracks, and then the rules.
## Without them it checks which rules are drawn.
## Run: godot --headless --fixed-fps 60 --path . -s tests/rule_race_test.gd -- 0 1 2

const RACING := 2
const DRIVING := 2


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var tracks: GDScript = load("res://menu/tracks.gd")
	var rules: GDScript = load("res://rules/house_rule.gd")
	var settings: GDScript = load("res://menu/settings.gd")
	settings.keeps_changes = false
	settings.robots = 7
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		quit(_test_draw(tracks, rules, settings))
		return
	seed(3)
	for rule in args.slice(1):
		await _race(tracks.scene_of(int(args[0])), int(rule), rules)
	quit()


func _test_draw(tracks: GDScript, rules: GDScript, settings: GDScript) -> int:
	var failures := 0
	var maps: Array = tracks.after_a_race()
	var with_some := 0
	var all_fit := true
	var all_leave := true
	for i in 500:
		var offers: Dictionary = rules.draw(maps, 3)
		with_some += int(not offers.is_empty())
		all_leave = all_leave and offers.size() < maps.size() - 1 and tracks.BREAK_ROOM not in offers
		var seen := []
		for which: int in offers:
			all_fit = all_fit and offers[which] in rules.for_map(which) and offers[which] != 3 and offers[which] not in seen
			seen.append(offers[which])
	var fits := true
	var seen_ever := {}
	for i in 200:
		var some: Array = tracks.some_after(2, func(_which: int) -> bool: return true)
		fits = fits and some.size() == 6 and some[5] == tracks.BREAK_ROOM and 2 not in some and tracks.STUNTS not in some
		for which: int in some:
			seen_ever[which] = true
	var early: Array = tracks.some_after(0, func(which: int) -> bool: return which in [0, 1, tracks.BREAK_ROOM])
	print("  %s six maps to pick from, with the Break Room and not the last one" % ("ok  " if fits else "FAIL"))
	print("  %s every other one comes up sometimes" % ("ok  " if seen_ever.size() == maps.size() - 1 else "FAIL"))
	print("  %s early on, what is open is there  %s" % ["ok  " if 0 in early and 1 in early and early.size() == 6 else "FAIL", early])
	failures += int(not fits) + int(seen_ever.size() != maps.size() - 1) + int(not (0 in early and 1 in early))
	var goes_with := true
	for which: int in range(Tracks.SOCCER):
		var wanted := 0
		for step in 30:
			wanted = rules.next_choice(which, wanted, 1)
			var ends_up: int = rules.settle(which, wanted, 3)
			goes_with = goes_with and (ends_up == wanted or wanted == rules.RANDOM and ends_up in rules.for_map(which) and ends_up != 3)
	settings.house_rules = false
	var none: Dictionary = rules.draw(maps)
	settings.house_rules = true
	for check: Array in [["there are always rules to vote for", with_some == 500], ["they suit the map, once each, and not the last one again", all_fit],
			["some races stay plain", all_leave], ["two open maps leave one plain", rules.draw([0, 1]).size() < 2], ["one open map gets none", rules.draw([0]).is_empty()], ["none when switched off", none.is_empty()], ["the first race gets the one picked", goes_with],
			["but not one the map does not go with", rules.settle(6, 1) == 0 and rules.settle(tracks.STUNTS, 3) == 0]]:
		failures += int(not check[1])
		print("  %s %s" % ["ok  " if check[1] else "FAIL", check[0]])
	return failures


func _race(scene: String, rule: int, rules: GDScript) -> void:
	var level: Node = load(scene).instantiate()
	level.rule = rule
	level.starts_by_itself = false
	root.add_child(level)
	var race: Node = level.get_node("Race")
	race.tour_seconds = 0.0
	race.laps = 1
	# The player's place is taken by one more robot.
	level._add_brain(level.player)
	await _wait(30)
	level._start_race()
	level._race.racers[0].dummy.get_node("Brain").get_ready()
	var on_foot := 0
	var falls := 0
	var was_limp := {}
	var steps := 0
	var from := Time.get_ticks_msec()
	while race.phase < 3 and steps < 60 * 200:
		await physics_frame
		steps += 1
		if race.phase == RACING:
			for racer in race.racers:
				var limp: bool = racer.dummy.state == 4
				falls += int(limp and not was_limp.get(racer, false))
				was_limp[racer] = limp
				on_foot += int(racer.dummy.state != DRIVING)
			if race._first_finish >= 0.0 and race.clock > race._first_finish + 40.0:
				break
	var done: Array = race.racers.filter(func(racer: Object) -> bool: return racer.finished_at >= 0.0).map(func(racer: Object) -> int: return roundi(racer.finished_at))
	print("%s | %s | %d of 8 home: %s | furthest behind lap %d part %d | %d falls, %.0f%% on foot | %.1f ms a step" % [scene.get_base_dir().get_file(), rules.NAMES[rule] if rule else "plain", done.size(), done, race.racers[-1].lap, race.racers[-1].part, falls, on_foot / 0.08 / maxf(steps, 1), float(Time.get_ticks_msec() - from) / steps])
	level.free()
	await _wait(5)


func _wait(steps: int) -> void:
	for i in steps:
		await physics_frame
