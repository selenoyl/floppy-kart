extends "res://tests/item_test.gd"
## Achievements are counted, paid and never given twice.
## Run: godot --headless --fixed-fps 60 --path . -s tests/feats_test.gd

const GLUE := 13
const MALFUNCTION := 14
const TENNIS := 19
const JETPACK := 21

var _feats: Script
## "credit", who, and then what, which may depend.
var _credits := RegEx.create_from_string("\"credit\", [^\"\\n]*, ([^\\n]*\")")
var _words := RegEx.create_from_string("\"(\\w+)\"")


func _run() -> void:
	seed(4)
	load("res://menu/settings.gd").keeps_changes = false
	_feats = load("res://feats/feats.gd")
	var wallet: Script = load("res://coins/wallet.gd")
	var ids := {}
	for feat: Array in _feats.ALL:
		ids[feat[0]] = true
	_check("no two share an id", ids.size() == _feats.ALL.size(), "%d of them" % ids.size())
	var untold := []
	for path in _scripts_in("res://"):
		for found in _credits.search_all(FileAccess.get_file_as_string(path)):
			for word in _words.search_all(found.get_string(1)):
				if word.get_string(1) not in load("res://feats/feat_watcher.gd").ONLY_HOST_KNOWS:
					untold.append([path.get_file(), word.get_string(1)])
	_check("guests get to hear of everything only the host sees", untold.is_empty(), str(untold))
	_box = load("res://levels/test_box.tscn").instantiate()
	root.add_child(_box)
	_player = _box.get_node("Player")
	_kart = _box.get_node("Kart")
	_items = _box.items
	_items._spots.clear()
	_other = _box.get_node("ParkedKarts/Parked1")
	_victim = _box.get_node("People/Person0")
	_box.get_node("People/BadDriver/Brain").set_physics_process(false)
	await _wait(0.5)
	_box.get_node("People/BadDriver").place_at(Vector3(-50, 0.1, 50), 0.0)

	await _set_up(-40.0, 0)
	Input.action_press("accelerate")
	await _wait(2.0)
	Input.action_release("accelerate")
	_check("driving is counted", _count("miles") > 0.01 and _count("top_speed") > 30, "%.2f miles, %d mph" % [_count("miles"), _count("top_speed")])

	await _set_up(14.0, TENNIS)
	Input.action_press("use_item")
	await _wait(2.0)
	Input.action_release("use_item")
	_check("tennis balls on karts are counted", _count("kart_balls") >= 5, str(_count("kart_balls")))
	await _set_up(9.0, GLUE)
	_press("use_item")
	await _wait(0.3)
	_check("so is glue", _count("glued") == 1 and _count("kinds_held") == 1)
	await _set_up(-40.0, MALFUNCTION)
	_press("use_item")
	await _wait(0.3)
	_check("and breaking things", _count("malfunctions") == 1)

	# Until the floor stops thumping.
	await _wait(9.5)
	var had: int = wallet.coins
	_victim.place_at(Vector3(30, 0.1, 40), 0.0)
	_player.place_at(Vector3(30, 0.1, 41.1), 0.0)
	await _wait(0.8)
	_player.item = 0
	Input.action_press("use_item")
	_press("use_item")
	await _wait(1.4)
	Input.action_release("use_item")
	await _wait(0.5)
	_check("a knockout is one punch and one knockout", _count("punches") == 1 and _count("knockouts") == 1, "%s and %s" % [_count("punches"), _count("knockouts")])
	_check("which pays", wallet.coins >= had + 35, "%d" % (wallet.coins - had))
	had = wallet.coins
	_feats.add("knockouts")
	_check("only once", wallet.coins == had and _count("knockouts") == 2)
	_player.item = JETPACK
	await _wait(0.1)
	_press("use_item")
	await _wait(2.0)
	_check("jetpacks are counted", _count("jets") == 1 and _count("jet_feet") > 5, "%.0f feet" % _count("jet_feet"))
	print("  done so far: ", _feats.done.keys())
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _count(what: String) -> float:
	return _feats.counts.get(what, 0.0)


func _scripts_in(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		if inner not in ["tests", "tools", "builds"] and not inner.begins_with("."):
			found.append_array(_scripts_in(folder.path_join(inner)))
	return found
