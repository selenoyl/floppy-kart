extends SceneTree
## Plays through the menus with nothing but a controller.
## Run: godot --headless --path . -s tests/pad_test.gd

var _fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, is_ok: bool, more := "") -> void:
	_fails += int(not is_ok)
	print("  ok   " if is_ok else "  FAIL ", what, "  ", more)


func _tap(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		event.pressure = float(down)
		Input.parse_input_event(event)
		for i in 3:
			await process_frame


func _focus() -> Control:
	return root.gui_get_focus_owner()


func _run() -> void:
	load("res://menu/settings.gd").keeps_changes = false
	var game: Node = load("res://menu/game.tscn").instantiate()
	root.add_child(game)
	for i in 30:
		await process_frame
	var menu: Node = game.get_node("StartMenu")
	var pad: Node = root.get_node("Pad")
	_check("something is lit up at the start", _focus() is Button, str(_focus()))
	for page: Array in [["OpenSettings", "Settings"], ["OpenControls", "Controls"], ["OpenFeats", "Achievements"], ["OpenCredits", "Credits"]]:
		menu.get_node("%" + page[0]).grab_focus()
		await _tap(JOY_BUTTON_A)
		var opened: bool = menu.get_node("%" + page[1]).visible
		await _tap(JOY_BUTTON_B)
		_check("A opens and B closes: " + page[1], opened and menu.get_node("%Main").visible)
	menu.open_join()
	await process_frame
	var code: LineEdit = menu.get_node("%Code")
	code.text = ""
	await _tap(JOY_BUTTON_A)
	_check("A on the code brings up the letters", pad._typing_in == code)
	await _tap(JOY_BUTTON_A)
	await _tap(JOY_BUTTON_DPAD_RIGHT)
	await _tap(JOY_BUTTON_A)
	await _tap(JOY_BUTTON_X)
	await _tap(JOY_BUTTON_A)
	_check("which can be typed and rubbed out", code.text == "QW", code.text)
	await _tap(JOY_BUTTON_B)
	_check("B puts them away, on the Join button", pad._typing_in == null and _focus() == menu.get_node("%JoinNow"), str(_focus()))
	await _tap(JOY_BUTTON_B)
	_check("and B again goes back", menu.get_node("%Main").visible)
	root.gui_release_focus()
	await _tap(JOY_BUTTON_DPAD_DOWN)
	_check("the D-pad finds a button when none is lit", _focus() is Button)
	game.queue_free()
	await process_frame
	var training: Node = load("res://training/training.tscn").instantiate()
	root.add_child(training)
	for i in 5:
		await physics_frame
	var jump: Label3D = training.get_node("Gates/Gate0/Board/Letter2_0")
	_check("the training signs name the controller's buttons", jump.text == "A", jump.text)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	Input.parse_input_event(key)
	for i in 5:
		await physics_frame
	_check("and the keys again after a key", jump.text == "SPACE", jump.text)
	print("%d failure(s)" % _fails)
	quit(_fails)
