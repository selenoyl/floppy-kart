extends SceneTree
## Runs two copies of the game that join each other, and checks that both see the
## same thing. Add "-- lag" to test over a poor connection.
## Run: godot --headless --path . -s tests/online_test.gd

const LIMP := 4

var _failures := 0
var _game: Node
var _args := OS.get_cmdline_user_args()
var _is_guest := "guest" in _args
var _lag := "lag" in _args
var _port := _first_port() + (10 if _lag else 0)
var _notes := {}
var _notes_file := "user://online_test_%d.json" % _port


## Which level to play, numbered as in Tracks.
func _level() -> int:
	return Tracks.STUNTS


## The basics are easier to test in the grey box than in the Stunt Bowl.
func _uses_grey_box() -> bool:
	return true


## Tests running at the same time need different ports.
func _first_port() -> int:
	return 24600 + 200 * int(OS.get_environment("N"))


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.max_fps = 120
	Tracks.uses_grey_box = _uses_grey_box()
	_game = load("res://menu/game.tscn").instantiate()
	root.add_child(_game)
	var settings: GDScript = load("res://menu/settings.gd")
	settings.keeps_changes = false
	settings.robots = _robots()
	# Routers have their own test.
	_game.online.doorway.is_used = false
	await _wait(0.3)
	if _is_guest:
		await _be_guest()
		quit()
		return
	print("== ", "Poor connection" if _lag else "Good connection")
	_test_codes()
	await _be_host()
	print("%d failure(s)" % _failures)
	quit(1 if _failures else 0)


func _test_codes() -> void:
	var codes: GDScript = load("res://online/join_code.gd")
	var all_good := true
	var caught := 0
	for i in 2000:
		var address := "%d.%d.%d.%d" % [randi() % 256, randi() % 256, randi() % 256, randi() % 256]
		var code: String = codes.from_address(address)
		all_good = all_good and codes.to_address(code.to_lower().replace("-", " ")) == address
		var letters: String = code.replace("-", "")
		var at := randi() % 7
		var wrong: String = codes.LETTERS[(codes.LETTERS.find(letters[at]) + 1 + randi() % 31) % 32]
		if codes.to_address(letters.left(at) + wrong + letters.substr(at + 1)) != address:
			caught += 1
	_check("codes turn back into addresses", all_good, codes.from_address("192.168.1.24"))
	_check("one wrong letter never gives the same address", caught == 2000)
	_check("nonsense codes are refused", codes.to_address("HELLO") == "" and codes.to_address("") == "" and codes.to_address("????-???") == "")


func _be_host() -> void:
	if _lag:
		var relay: Node = load("res://tests/lag_relay.gd").new()
		relay.delay_ms = 60
		relay.uneven_ms = 30
		relay.loss = 0.05
		root.add_child(relay)
		relay.start(_port + 1, _port)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_notes_file))
	_game.online.port = _port
	_game.get_node("StartMenu").host.emit()
	await _wait(0.2)
	_check("hosting gives a code", _game.online.code.length() == 8, _game.online.code)
	var arguments := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", get_script().resource_path, "--", "guest"]
	if _lag:
		arguments.append("lag")
	var guest_process := OS.create_process(OS.get_executable_path(), arguments)
	await _until(func() -> bool: return _game.online.members.size() == 2, 15.0)
	_check("guest arrives in the lobby", _game.online.members.size() == 2 and _game._level == null)
	await _in_lobby()
	_game.online.level = _level()
	_game.get_node("StartMenu").start.emit()
	await _until(func() -> bool: return _game._level != null and _players().size() == 2, 15.0)
	_check("guest arrives", _players().size() == 2)
	if _players().size() < 2:
		OS.kill(guest_process)
		return
	var me: Node = _dummy(1)
	var guest: Node = _dummy(_players().keys().max())
	_check("different colours", me.paint != guest.paint)

	await _host_plays(me, guest)


## Host only: before anyone starts.
func _in_lobby() -> void:
	pass


func _host_plays(me: Node, guest: Node) -> void:
	# The guest follows its own list of moves, which this waits for.
	var start: Vector3 = guest.global_position
	await _until(func() -> bool: return guest.global_position.distance_to(start) > 5.0, 10.0)
	_check("guest runs", guest.global_position.distance_to(start) > 5.0)
	await _until(func() -> bool: return guest.velocity.y > 5.0, 10.0)
	_check("guest jumps", guest.velocity.y > 5.0)
	await _until(func() -> bool: return guest.state == LIMP, 10.0)
	_check("guest goes limp", guest.state == LIMP)
	await _until(func() -> bool: return guest.state == 0, 10.0)
	await _wait(1.5)
	var guest_rests: Vector3 = guest.global_position

	# Now the host looks about and moves, and the guest watches.
	var camera: Node = _game._level.get_node("FollowCamera")
	camera.yaw += 0.8
	await _wait(0.8)
	camera.yaw -= 0.8
	await _wait(0.4)
	Input.action_press("move_back")
	await _wait(1.5)
	Input.action_release("move_back")
	await _wait(1.0)
	_game._level.get_node("Player").flop()
	await _until(func() -> bool: return me.state == 0, 10.0)
	# Knocks the guest down in a way its own PC could not have known about.
	guest.go_limp(Vector3(4, 6, 0))
	await _until(func() -> bool: return guest.state == 0, 10.0)
	guest.global_position = Vector3(5, -12, 5)
	await _wait(2.0)
	var me_rests: Vector3 = me.global_position
	var guest_ends: Vector3 = guest.global_position
	_check("guest falling off the map is put back", guest_ends.y > -1.0)
	_game.back_to_menu()
	await _until(func() -> bool: return FileAccess.file_exists(_notes_file), 12.0)
	var file := FileAccess.open(_notes_file, FileAccess.READ)
	if file == null:
		_check("guest reports back", false)
		return
	var notes: Dictionary = str_to_var(file.get_as_text())
	_check("guest's own dummy responds at once", notes.response_steps <= 2, "%d steps" % notes.response_steps)
	_check("both agree where the guest stopped", notes.first_rest.distance_to(guest_rests) < 0.1, "%.3f m apart" % notes.first_rest.distance_to(guest_rests))
	_check("guest is rarely corrected while running", notes.run_correction < 0.35, "most %.2f m" % notes.run_correction)
	_check("guest sees the host run smoothly", notes.host_moved > 5.0 and notes.host_biggest_step < 0.25, "%.1f m, biggest step %.2f m" % [notes.host_moved, notes.host_biggest_step])
	_check("guest sees where the host looks", notes.host_looked > 0.6, "%.2f" % notes.host_looked)
	_check("guest sees the host go limp", notes.host_was_limp)
	_check("guest is knocked down by the host's say", notes.was_knocked_down)
	_check("both agree where the host is", notes.host_rest.distance_to(me_rests) < 0.1, "%.3f m apart" % notes.host_rest.distance_to(me_rests))
	_check("both agree where the guest ends up", notes.last_rest.distance_to(guest_ends) < 0.1, "%.3f m apart" % notes.last_rest.distance_to(guest_ends))
	_check("guest is told the host left", notes.message.contains("host"), notes.message)
	_check("back at the menu with nothing left over", notes.at_menu and _game._level == null and get_nodes_in_group("dummies").size() == 3)


func _be_guest() -> void:
	_game.online.port = _port + (1 if _lag else 0)
	_game.get_node("StartMenu").join.emit(load("res://online/join_code.gd").from_address("127.0.0.1"))
	await _until(func() -> bool: return _game._level != null and _players().size() == 2, 20.0)
	if _players().size() < 2:
		return
	await _wait(1.0)
	var me: Node = _game._level.get_node("Player")
	var host: Node = _dummy(1)
	var sync: Node = _game._level.get_node("WorldSync")
	await _guest_plays(me, host, sync)


func _guest_plays(me: Node, host: Node, sync: Node) -> void:
	Input.action_press("move_forward")
	var start: Vector3 = me.global_position
	_notes.response_steps = 0
	while me.global_position.distance_to(start) < 0.001 and _notes.response_steps < 60:
		await physics_frame
		_notes.response_steps += 1
	_notes.run_correction = 0.0
	for i in 120:
		await physics_frame
		if i == 60:
			Input.action_press("steer_right")
		_notes.run_correction = maxf(_notes.run_correction, sync._correction.length())
	Input.action_release("steer_right")
	_press("jump")
	await _wait(1.0)
	_press("go_limp")
	await _wait(0.2)
	Input.action_release("go_limp")
	Input.action_release("move_forward")
	await _until(func() -> bool: return me.state == 0, 10.0)
	await _wait(1.5)
	_notes.first_rest = me.global_position

	var host_start: Vector3 = host.global_position
	var last := host_start
	_notes.host_biggest_step = 0.0
	_notes.host_moved = 0.0
	_notes.host_was_limp = false
	_notes.host_looked = 0.0
	_notes.was_knocked_down = false
	while _game._level:
		await physics_frame
		if _game._level == null:
			break
		if host.state == LIMP:
			_notes.host_was_limp = true
		elif not _notes.host_was_limp:
			_notes.host_biggest_step = maxf(_notes.host_biggest_step, last.distance_to(host.global_position))
			_notes.host_moved = maxf(_notes.host_moved, host_start.distance_to(host.global_position))
			last = host.global_position
		if me.state == LIMP:
			_notes.was_knocked_down = true
		_notes.host_looked = maxf(_notes.host_looked, absf(host._look.y))
		_notes.host_rest = host.global_position
		_notes.last_rest = me.global_position
	_notes.at_menu = _game.get_node("StartMenu").visible
	_notes.message = _game.get_node("StartMenu/%Message").text
	var file := FileAccess.open(_notes_file + ".part", FileAccess.WRITE)
	file.store_string(var_to_str(_notes))
	file.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(_notes_file + ".part"), ProjectSettings.globalize_path(_notes_file))


func _players() -> Dictionary:
	var sync: Node = _game._level.get_node_or_null("WorldSync") if _game._level else null
	if sync == null:
		sync = _game.get_node_or_null("BreakRoom/WorldSync")
	var found := {}
	if sync:
		for id: int in sync.people():
			found[id] = sync.players[id]
	return found


func _dummy(id: int) -> Node:
	return _players()[id].dummy


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	Input.action_press(action)


func _until(done: Callable, seconds: float) -> void:
	var steps := 0
	while not done.call() and steps < seconds * 60.0:
		await physics_frame
		steps += 1


func _wait(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await physics_frame


func _check(what: String, passed: bool, detail := "") -> void:
	if not passed:
		_failures += 1
	print("  %s %s  %s" % ["ok  " if passed else "FAIL", what, detail])


func _robots() -> int:
	return 6
