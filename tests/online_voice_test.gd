extends "res://tests/online_test.gd"
## Two copies of the game talk to each other: in the lobby, near and far apart
## in a level, and with one of them muted. Add "-- lag" for a poor connection.
## Run: godot --headless --path . -s tests/online_voice_test.gd

const RATE := 48000.0

var _time := 0.0
var _is_talking := false
var _link: Node


func _first_port() -> int:
	return 27640 + 200 * int(OS.get_environment("N"))


func _initialize() -> void:
	_link = load("res://tests/test_link.gd").new()
	_link.name = "Link"
	root.add_child(_link)
	process_frame.connect(_talk)
	super()


## Says "aaaah" into the microphone for as long as it should.
func _talk() -> void:
	if _game == null or not _game.is_node_ready():
		return
	if _is_talking:
		var frames := PackedVector2Array()
		for i in int(root.get_process_delta_time() * RATE):
			_time += 1.0 / RATE
			frames.append(Vector2.ONE * (0.12 * sin(_time * TAU * 200.0) + 0.06 * sin(_time * TAU * 800.0)))
		_game.online.voice.say(frames, RATE)


func _set_talking(on: bool) -> void:
	_is_talking = on
	if on:
		Input.action_press("talk")
	else:
		Input.action_release("talk")


## Whom this copy hears, and whether from somewhere in particular.
func _hears(id: int) -> bool:
	var voices: Dictionary = _game.online.voice.voices
	return id in voices and voices[id].silent_for < 0.25


func _in_lobby() -> void:
	await _until(func() -> bool: return _players().size() == 2, 10.0)
	var id: int = _players().keys().max()
	_set_talking(true)
	await _until(func() -> bool: return _hears(id), 8.0)
	_check("the host hears the guest in the Break Room", _hears(id))
	await _wait(1.0)
	var voice: Node = _game.online.voice.voices.get(id)
	if voice == null:
		return
	_check("from where the guest stands", not voice.is_flat())
	_check("the guest's head moves", _dummy(id).get_node("Parts/Head/Skin/Talk").visible and _dummy(id).get_node("Parts/Head/Skin").scale.y > 1.03)
	await _until(func() -> bool: return _link.notes.get("hears_host", false), 5.0)
	_check("the guest hears the host", _link.notes.get("hears_host", false))
	var least := 100000
	for i in 60:
		await _wait(0.05)
		least = mini(least, voice.waiting_frames())
	_check("without gaps", least > 0 or _lag, "at least %d ms in hand" % (least / 16.0))
	_set_talking(false)
	await _until(func() -> bool: return not _link.notes.get("hears_host", true), 5.0)
	_check("letting go of the button ends it", not _link.notes.get("hears_host", true))
	_game.online.voice.muted[id] = true
	await _wait(0.6)
	_check("a muted guest is quiet", not _hears(id))
	_game.online.voice.muted.clear()


func _host_plays(_me: Node, guest: Node) -> void:
	var id: int = _players().keys().max()
	_set_talking(true)
	await _until(func() -> bool: return _hears(id) and _link.notes.get("hears_host", false), 10.0)
	_check("they hear each other in a level", _hears(id) and _link.notes.get("hears_host", false))
	guest.place_at(guest.global_position + Vector3(0, 90, 0), 0.0)
	await _wait(0.8)
	_check("but not from far off", not _hears(id) and not _link.notes.get("hears_host", true), "%d m" % guest.global_position.distance_to(_me.global_position))
	_game.online.is_voting = true
	_game.online.vote_left = 100.0
	await _wait(0.8)
	_check("except while voting", _hears(id) and _game.online.voice.voices[id].is_flat() and _link.notes.get("hears_host", false))
	_game.online.is_voting = false
	_game.back_to_menu()
	await _wait(0.3)
	_check("nobody is left talking at the menu", _game.online.voice.voices.is_empty())


func _be_guest() -> void:
	_game.online.port = _port + (1 if _lag else 0)
	_game.get_node("StartMenu").join.emit(load("res://online/join_code.gd").from_address("127.0.0.1"))
	await _until(func() -> bool: return _game.online.members.size() == 2, 20.0)
	_set_talking(true)
	while _game.online.is_online():
		_link.report.rpc_id(1, {hears_host = _hears(1)})
		await _wait(0.1)
