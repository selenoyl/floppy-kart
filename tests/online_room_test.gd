extends "res://tests/online_test.gd"
## Two copies of the game wait in the Break Room together. Checks that both see
## each other's clothes, missing limbs, pool shots, coins and open doors.
## Add "-- lag" to test over a poor connection.
## Run: godot --headless --path . -s tests/online_room_test.gd

const GUEST_LOOK := 0x3000025
const HOST_LOOK := 0x412
const LATER_LOOK := 0x413
const CUE := 20


func _first_port() -> int:
	return 24640 + 200 * int(OS.get_environment("N"))


func _run() -> void:
	load("res://menu/settings.gd").keeps_changes = false
	var wallet: GDScript = load("res://coins/wallet.gd")
	# Set once the game has read the real one.
	process_frame.connect(func() -> void:
		wallet.look = GUEST_LOOK if _is_guest else HOST_LOOK
		load("res://menu/settings.gd").username = "Guesty" if _is_guest else "  Hosty\n"
		wallet.coins = 100, CONNECT_ONE_SHOT)
	await super()


func _in_lobby() -> void:
	var room: Node = _game._room
	await _until(func() -> bool: return _players().size() == 2, 10.0)
	await _wait(1.5)
	var me: Node = _dummy(1)
	var guest: Node = _dummy(_players().keys().max())
	_check("host sees the guest's name", _game.online.name_of(guest_slot()) == "Guesty", _game.online.name_of(guest_slot()))
	_check("host sees what the guest wears", guest.look == GUEST_LOOK, "%x" % guest.look)
	load("res://coins/wallet.gd").wear(LATER_LOOK)
	room.change_look(LATER_LOOK)
	me.place_at(room.get_node("Doors/LabTrack").global_position + Vector3(-1.5, 0, 0), 0.0)
	var pool: Node = room.get_node("Pool")
	room.get_node("Jukebox").pick(3)
	# The guest takes this shot, see below.
	guest.item = CUE
	guest.place_at(pool.to_global(Vector3(-2.7, 0.05, 0)), -PI / 2.0)
	await _until(func() -> bool: return not pool.is_still(), 12.0)
	_check("the guest takes a shot by clicking and dragging", not pool.is_still() and pool._speeds[0].length() > 3.0, "%.1f m/s" % pool._speeds[0].length())
	guest.lost = 9
	guest._limbs_back_in = 30.0
	await _until(pool.is_still, 20.0)
	var golf: Node = room.get_node("Patio/Golf")
	var ball: Object = golf._start(guest_slot(), 0)
	if ball:
		golf.putt(ball, Vector2(0.05, 1.0).normalized(), 0.3)
		await _wait(4.0)
		_notes.golf = [ball.strokes, ball.hole, ball.place]
	room.coins.reward(guest, 7)
	await _wait(1.0)
	_notes.places = pool._places.duplicate()


func guest_slot() -> int:
	return _game.online.members[_game.online.members.keys().max()]


func _host_plays(_me: Node, _guest: Node) -> void:
	await _until(func() -> bool: return FileAccess.file_exists(_notes_file), 12.0)
	var file := FileAccess.open(_notes_file, FileAccess.READ)
	if file == null:
		_check("guest reports back", false)
		return
	var notes: Dictionary = str_to_var(file.get_as_text())
	_check("guest sees the host's name", notes.host_name == "Hosty", notes.host_name)
	_check("guest sees what the host wears", notes.first_look == HOST_LOOK, "%x" % notes.first_look)
	_check("and what they change into", notes.later_look == LATER_LOOK, "%x" % notes.later_look)
	_check("guest sees itself lose an arm and a leg", notes.lost == 9)
	_check("guest sees the door open for the host", notes.shutter > 2.0, "%.1f m" % notes.shutter)
	_check("guest gets paid", notes.coins > 100, "%d" % notes.coins)
	var furthest := 0.0
	for i in _notes.places.size():
		furthest = maxf(furthest, _notes.places[i].distance_to(notes.places[i]))
	_check("both agree where the balls are", furthest < 0.001, "%.3f m apart" % furthest)
	_check("guest saw them roll", notes.steps > 20, "%d moves" % notes.steps)
	var mine: Array = _notes.get("golf", [])
	_check("both agree on the guest's golf ball", mine.size() == 3 and notes.golf.size() == 3 and mine[0] == 1 and notes.golf[0] == 1 and mine[1] == notes.golf[1] and mine[2].distance_to(notes.golf[2]) < 0.05, "%s and %s" % [mine, notes.golf])
	_check("guest sees the golfers' balls too", notes.golf_balls == 4, "%d balls" % notes.golf_balls)
	_check("both hear the same tune", notes.tune == 3, "%d" % notes.tune)
	_check("they are still dressed in the race", notes.race_look == LATER_LOOK, "%x" % notes.race_look)
	_game.back_to_menu()


func _be_guest() -> void:
	_game.online.port = _port + (1 if _lag else 0)
	_game.get_node("StartMenu").join.emit(load("res://online/join_code.gd").from_address("127.0.0.1"))
	await _until(func() -> bool: return _game._room != null and _players().size() == 2, 20.0)
	var room: Node = _game._room
	_notes = {first_look = 0, later_look = 0, lost = 0, shutter = 0.0, coins = 0, steps = 0, places = [], tune = -1, golf = [], golf_balls = 0, host_name = ""}
	var before := 0
	_take_shot(room)
	while _game._level == null:
		await physics_frame
		if _game._level or not is_instance_valid(room) or _players().size() < 2:
			continue
		var look: int = _dummy(1).look
		if _notes.first_look == 0:
			_notes.first_look = look
		_notes.later_look = look
		_notes.host_name = _game.online.name_of(0)
		_notes.lost |= room.player.lost
		_notes.shutter = maxf(_notes.shutter, room.get_node("Doors/LabTrack/Shutter").position.y)
		_notes.coins = load("res://coins/wallet.gd").coins
		var pool: Node = room.get_node("Pool")
		if pool._places.hash() != before:
			before = pool._places.hash()
			_notes.steps += 1
		_notes.places = pool._places.duplicate()
		var golf: Node = room.get_node("Patio/Golf")
		var ball: Object = golf.ball_of(room.player)
		if ball:
			_notes.golf = [ball.strokes, ball.hole, ball.place]
		_notes.golf_balls = golf.balls.size()
		_notes.tune = room.get_node("Jukebox").tune
	await _until(func() -> bool: return _players().size() == 2, 10.0)
	await _wait(1.5)
	_notes.race_look = _dummy(1).look
	var file := FileAccess.open(_notes_file + ".part", FileAccess.WRITE)
	file.store_string(var_to_str(_notes))
	file.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(_notes_file + ".part"), ProjectSettings.globalize_path(_notes_file))
	await _wait(1.0)


## Clicks once, then drags the mouse back and lets go.
func _take_shot(room: Node) -> void:
	var me: Node = room.player
	var camera: Node = room.get_node("FollowCamera")
	await _until(func() -> bool: return me.item == CUE, 12.0)
	camera.yaw = -PI / 2.0 - 0.02
	await _wait(0.4)
	_click(true)
	await _wait(0.1)
	_click(false)
	await _wait(0.8)
	_click(true)
	await _wait(0.1)
	for i in 20:
		camera._look(Vector2(0, -0.04))
		await physics_frame
	await _wait(0.3)
	_click(false)


func _click(is_down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = is_down
	Input.parse_input_event(event)
