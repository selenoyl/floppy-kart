extends Node
## Loads every script and starts every map in the packaged game. The engine in
## there turns down things that the editor lets through. See run.sh.


func _ready() -> void:
	if not OS.has_environment("PART"):
		return
	process_mode = PROCESS_MODE_ALWAYS
	_check.call_deferred()


func _check() -> void:
	# A quarter of the maps each, side by side.
	var part := int(OS.get_environment("PART"))
	var count := 0
	var bad := 0
	for path in _scripts("res://"):
		count += 1
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate() and not script.is_abstract():
			bad += 1
			print("BAD ", path)
	print("%d scripts, %d bad" % [count, bad])
	await get_tree().process_frame
	var game: Node = get_tree().current_scene
	for which in range(part, Tracks.SCENES.size(), 4):
		game._start_level(which, false)
		for i in 45:
			await get_tree().physics_frame
		print("started ", game._level.scene_file_path if game._level else "nothing")
		game.back_to_menu()
		await get_tree().physics_frame
	get_tree().quit(bad)


func _scripts(folder: String) -> Array[String]:
	var found: Array[String] = []
	for name in ResourceLoader.list_directory(folder):
		var path := folder.path_join(name)
		if name.ends_with("/"):
			found.append_array(_scripts(path.trim_suffix("/")))
		elif name.ends_with(".gd"):
			found.append(path)
	return found
