extends "res://tests/online_test.gd"
## Two copies of the game play poker together until the host starts a race in the
## middle of a hand. Checks that both agree on the coins, that nobody is told
## what others hold, and that everyone gets their coins back.
## Add "-- lag" to test over a poor connection.
## Run: godot --headless --path . -s tests/online_poker_test.gd

const CALL := 1
const SHOWDOWN := 5
const BACK := 52
const PLAY_SECONDS := 50.0

var _wallet: GDScript


func _first_port() -> int:
	return 25640 + 200 * int(OS.get_environment("N"))


func _run() -> void:
	load("res://menu/settings.gd").keeps_changes = false
	_wallet = load("res://coins/wallet.gd")
	process_frame.connect(func() -> void: _wallet.coins = 200, CONNECT_ONE_SHOT)
	await super()


## Plays along for one frame, and keeps an eye on things.
func _play(table: Node, seat: int) -> void:
	if table.turn == seat and table.turn_left < 24.0:
		table.move(CALL)
	var is_over: bool = table.stage in [0, SHOWDOWN]
	if _notes.was_over and not is_over and table.places[seat].cards:
		_notes.hands += 1
	_notes.was_over = is_over
	if is_over:
		return
	for i in table.places.size():
		if i != seat and table.places[i].cards.any(func(card: int) -> bool: return card != BACK):
			_notes.leaked = true


func _new_notes() -> Dictionary:
	return {was_over = true, hands = 0, leaked = false, sat = false, stake = 0, coins = 0, after = 0}


func _in_lobby() -> void:
	var table: Node = _game._room.get_node("Poker")
	_notes = _new_notes()
	await _until(func() -> bool: return _players().size() == 2, 10.0)
	await _wait(1.0)
	table.sit(0, 100)
	await _until(func() -> bool: return table.places[3].owner > 1, 10.0)
	_check("the guest gets a seat", table.places[3].owner > 1 and table.places[0].owner == 1)
	var ends := Time.get_ticks_msec() + int(PLAY_SECONDS * 1000.0)
	# Stops in the middle of a hand, with some coins in the pot.
	while Time.get_ticks_msec() < ends or _notes.was_over or table.pot < 12:
		await physics_frame
		_play(table, 0)
		if Time.get_ticks_msec() > ends + 60000:
			break
	_check("the host is dealt in", _notes.hands > 0, "%d hands" % _notes.hands)
	# Calling every hand, it sometimes runs out of coins and has to get up.
	_check("the host sees the guest sitting", table.places[3].owner <= 1 or _dummy(_players().keys().max()).is_sitting())
	_check("only the host's PC knows all the cards", not _notes.leaked)
	await _wait(0.4)
	_notes.stake = table.places[3].chips + table.places[3].put_in


func _host_plays(_me: Node, _guest: Node) -> void:
	await _until(func() -> bool: return FileAccess.file_exists(_notes_file), 12.0)
	var file := FileAccess.open(_notes_file, FileAccess.READ)
	if file == null:
		_check("guest reports back", false)
		return
	var notes: Dictionary = str_to_var(file.get_as_text())
	_check("the guest is dealt in", notes.hands > 0, "%d hands" % notes.hands)
	_check("the guest sees itself sitting", notes.sat)
	_check("the guest is never told what others hold", not notes.leaked)
	_check("both agree what the guest has on the table", absi(notes.stake - _notes.stake) <= 4, "%d and %d" % [notes.stake, _notes.stake])
	_check("and it comes back when the race starts", notes.after == notes.coins + notes.stake, "%d + %d = %d" % [notes.coins, notes.stake, notes.after])
	_game.back_to_menu()


func _be_guest() -> void:
	_game.online.port = _port + (1 if _lag else 0)
	_game.get_node("StartMenu").join.emit(load("res://online/join_code.gd").from_address("127.0.0.1"))
	await _until(func() -> bool: return _game._room != null and _players().size() == 2, 20.0)
	var room: Node = _game._room
	var table: Node = room.get_node("Poker")
	_notes = _new_notes()
	table.sit(3, 100)
	while _game._level == null:
		await physics_frame
		if _game._level or not is_instance_valid(room) or not is_instance_valid(table) or not table.is_inside_tree():
			continue
		if table.my_seat() < 0:
			continue
		_play(table, 3)
		_notes.sat = _notes.sat or room.player.is_sitting()
		_notes.stake = table._at_stake
		_notes.coins = _wallet.coins
	_notes.after = _wallet.coins
	var file := FileAccess.open(_notes_file + ".part", FileAccess.WRITE)
	file.store_string(var_to_str(_notes))
	file.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(_notes_file + ".part"), ProjectSettings.globalize_path(_notes_file))
	await _wait(1.0)
