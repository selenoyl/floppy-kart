extends SceneTree
## Whatever turns up while playing should have been drawn before, or it freezes
## the game for a moment. Plays maps with robots and every item, and lists what
## the loading screen missed.
## Run: godot --headless --fixed-fps 60 --path . -s tests/warm_up_test.gd [-- res://a.tscn ...]

const SECONDS := 26.0
const EVERY := 6

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings: Script = load("res://menu/settings.gd")
	settings.keeps_changes = false
	settings.robots = 11
	var paths := OS.get_cmdline_user_args()
	for path: String in paths if paths else load("res://menu/tracks.gd").SCENES:
		await _play(path)
	print("%d failure(s)" % _failures)
	quit(1 if _failures else 0)


func _play(path: String) -> void:
	var warm_up: Script = load("res://levels/warm_up.gd")
	var level: Node3D = load(path).instantiate()
	root.add_child(level)
	await physics_frame
	var warmth: Node = warm_up.new()
	warmth.level = level
	warmth._things = Node3D.new()
	level.add_child(warmth._things)
	warmth._gather()
	var known := {}
	for thing in warmth._things.find_children("*", "GeometryInstance3D", true, false):
		for key: String in warm_up._keys_of(thing):
			known[key] = true
	warmth._things.free()
	warmth.free()
	var me: Node3D = level.player
	me.get_node("PlayerInput").process_mode = Node.PROCESS_MODE_DISABLED
	var missed := {}
	for i in roundi(SECONDS * 60.0):
		if i % 45 == 0:
			me.item = i / 45 % 25 + 1
		elif i % 45 == 15:
			level.items.use(me)
		elif i == 700:
			me.go_limp(Vector3.UP * 4.0)
		elif i == 1300:
			level.items.explode(me.global_position + Vector3.RIGHT)
		await physics_frame
		if i % EVERY:
			continue
		for thing: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
			if not thing.is_visible_in_tree() or thing is CPUParticles3D and not thing.emitting:
				continue
			for key: String in warm_up._keys_of(thing):
				if key not in known:
					known[key] = true
					missed[key] = "%.1f s  %s" % [i / 60.0, level.get_path_to(thing)]
	for key: String in missed:
		print("      %s   %s" % [missed[key], key.left(60)])
	_check("%s: nothing new turns up while playing" % path.get_file(), missed.is_empty(), "%d looks" % known.size())
	level.free()
	await process_frame


func _check(what: String, passed: bool, detail := "") -> void:
	print("%s  %s%s" % ["ok  " if passed else "FAIL", what, "  (%s)" % detail if detail else ""])
	if not passed:
		_failures += 1
