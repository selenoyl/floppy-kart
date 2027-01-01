extends SceneTree
## Three dares a day: the same all day, only what can be done, paid once.
## Run: godot --headless --path . -s tests/dares_test.gd

var _failures := 0


func _initialize() -> void:
	load("res://menu/settings.gd").keeps_changes = false
	var dares: GDScript = load("res://dares/dares.gd")
	var feats: GDScript = load("res://feats/feats.gd")
	var wallet: GDScript = load("res://coins/wallet.gd")
	var ids := {}
	var watched := FileAccess.get_file_as_string("res://feats/feat_watcher.gd")
	var known := {}
	for feat: Array in feats.ALL:
		known[feat[3]] = true
	var all_counted := true
	for dare: Array in dares.ALL:
		ids[dare[0]] = true
		all_counted = all_counted and (dare[2] in known or '"%s"' % dare[2] in watched)
	_check("about thirty, all different, all things that get counted", ids.size() == dares.ALL.size() and ids.size() >= 30 and all_counted)
	feats.counts = {}
	var fair := true
	var seen := {}
	for i in 400:
		var picked: Array = dares.pick("day %d" % i)
		fair = fair and picked.size() == 3 and str(picked) == str(dares.pick("day %d" % i))
		for dare: Array in picked:
			fair = fair and dare[5] in [-1, Tracks.LAB, Tracks.SOCCER, Tracks.ISLAND, Tracks.SNOW, Tracks.CITY, Tracks.FORT, Tracks.RINK]
			seen[dare[0]] = true
		fair = fair and picked[0] != picked[1] and picked[1] != picked[2] and picked[0] != picked[2]
	_check("the same all day, and never on a map that is closed", fair)
	_check("everything gets its turn", seen.size() == dares.ALL.filter(func(dare: Array) -> bool: return dare[5] in [-1, Tracks.LAB, Tracks.SOCCER, Tracks.ISLAND, Tracks.SNOW, Tracks.CITY, Tracks.FORT, Tracks.RINK]).size())

	dares.refresh("2030-01-01")
	dares.today = [["a", "Land 3 punches", "punches", 3, 40, -1, false], ["b", "Go 70 mph", "top_speed", 70, 50, -1, true], ["c", "Win", "wins", 1, 60, -1, false]]
	dares.progress = {a = 0.0, b = 0.0, c = 0.0}
	dares.refresh("2030-01-01")
	feats.counts = {"top_speed": 200.0}
	for i in 2:
		feats.add("punches")
		feats.reach("top_speed", 60)
	_check("not done yet", feats.fresh.filter(func(notice: Array) -> bool: return notice[1] == "Daily dare").is_empty() and dares.progress.b == 60.0)
	var before: int = wallet.coins
	for i in 5:
		feats.add("punches")
		feats.reach("top_speed", 75 + i)
	var notices: Array = feats.fresh.filter(func(notice: Array) -> bool: return notice[1] == "Daily dare")
	_check("done, said and paid once each, whatever the record is", notices.size() == 2 and wallet.coins - before >= 90 and dares.is_done(dares.today[0]) and not dares.is_done(dares.today[2]), str(wallet.coins - before))
	dares.refresh("2030-01-02")
	_check("the next day there are new ones", dares.day == "2030-01-02" and dares.today.size() == 3 and dares.progress.values() == [0.0, 0.0, 0.0])
	print("%d failure(s)" % _failures)
	quit(1 if _failures else 0)


func _check(what: String, is_good: bool, detail := "") -> void:
	_failures += int(not is_good)
	print("  %s %s%s" % ["ok  " if is_good else "FAIL", what, "  (%s)" % detail if detail else ""])
