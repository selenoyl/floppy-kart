extends SceneTree
## Visits maps and looks for nodes that were made but never put anywhere, and so
## are never freed. One Label3D like that is enough to crash the engine when the
## game is closed.
## godot --headless --path . --fixed-fps 60 -s tests/leftover_check.gd -- res://a.tscn


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	load("res://menu/settings.gd").robots = 2
	load("res://menu/settings.gd").keeps_changes = false
	var failures := 0
	for path in OS.get_cmdline_user_args():
		var before := Node.get_orphan_node_ids()
		var level: Node = load(path).instantiate()
		root.add_child(level)
		for i in 30:
			await physics_frame
		level.free()
		for i in 3:
			await physics_frame
		var left := {}
		for id in Node.get_orphan_node_ids():
			var node: Node = instance_from_id(id) if id not in before else null
			if node and node.get_parent() == null:
				var what := "%s %s" % [node.get_class(), node.name]
				left[what] = left.get(what, 0) + 1
		failures += left.size()
		print("%s %s %s" % ["FAIL" if left.size() else "  ok", path.get_file(), left if left.size() else ""])
	quit(failures)
