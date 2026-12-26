extends "res://tests/online_test.gd"
## Two copies of the game play blackjack and the slot machines, until the host
## starts a race in the middle of a hand. Checks that both see the same cards,
## bets and reels, and that nobody's coins get lost.
## Add "-- lag" to test over a poor connection.
## Run: godot --headless --path . -s tests/online_casino_test.gd

const BETTING := 0
const PLAYING := 2
const PAYING := 4
const BACK := 52

var _wallet: GDScript


func _first_port() -> int:
	return 26640 + 200 * int(OS.get_environment("N"))


func _run() -> void:
	load("res://menu/settings.gd").keeps_changes = false
	_wallet = load("res://coins/wallet.gd")
	process_frame.connect(func() -> void: _wallet.coins = 500, CONNECT_ONE_SHOT)
	await super()


func _in_lobby() -> void:
	var room: Node = _game._room
	var table: Node = room.get_node("Blackjack")
	var slots: Node = room.get_node("Slots")
	_notes = {hands = [], spins = 0, reels = []}
	await _until(func() -> bool: return _players().size() == 2, 10.0)
	await _until(func() -> bool: return slots.machines[2].stopped == 3 and slots.machines[2].who > 1, 12.0)
	_check("the host sees the guest pull a lever", slots.machines[2].who > 1)
	_notes.reels = slots.machines[2].stops.duplicate()
	table.bet(0, 10)
	var was := BETTING
	var ends := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < ends and _notes.hands.size() < 3:
		await physics_frame
		if table.turn == 0 and table.time_left < 19.5:
			table.move(1)
		if table.stage == PAYING and was != PAYING:
			_notes.hands.append([table.dealer_cards.duplicate(), table.seats[3].cards.duplicate(), table.seats[3].won])
		if table.stage == BETTING and table.seats[0].bet == 0 and _wallet.coins >= 10:
			table.bet(0, 10)
		was = table.stage
	await _until(func() -> bool: return table.stage == PLAYING and table.seats[3].bet > 0, 25.0)
	await _wait(0.5)


func _host_plays(_me: Node, _guest: Node) -> void:
	await _until(func() -> bool: return FileAccess.file_exists(_notes_file), 12.0)
	var file := FileAccess.open(_notes_file, FileAccess.READ)
	if file == null:
		_check("guest reports back", false)
		return
	var notes: Dictionary = str_to_var(file.get_as_text())
	_check("both see the same reels", notes.reels == _notes.reels, str(notes.reels))
	_check("the guest pays for it and gets the prize", notes.after_slots == 490 + notes.prize, "%d with a prize of %d" % [notes.after_slots, notes.prize])
	_check("both see the same hands", notes.hands.slice(0, 3) == _notes.hands, "%d" % notes.hands.size())
	_check("the guest never sees the dealer's hidden card", not notes.leaked)
	_check("the guest sees itself sitting", notes.sat)
	_check("the guest's bet comes back when the race starts", notes.after == notes.before + notes.stake and notes.stake > 0, "%d + %d = %d" % [notes.before, notes.stake, notes.after])
	_game.back_to_menu()


func _be_guest() -> void:
	_game.online.port = _port + (1 if _lag else 0)
	load("res://feats/feats.gd").add("coins", 100)
	_game.get_node("StartMenu").join.emit(load("res://online/join_code.gd").from_address("127.0.0.1"))
	await _until(func() -> bool: return _game._room != null and _players().size() == 2, 20.0)
	var room: Node = _game._room
	var table: Node = room.get_node("Blackjack")
	var slots: Node = room.get_node("Slots")
	_notes = {hands = [], reels = [], prize = 0, after_slots = 0, leaked = false, sat = false, stake = 0, before = 0, after = 0}
	await _wait(1.0)
	_wallet.coins = 500
	slots.pull(2)
	await _until(func() -> bool: return slots._paid == 0 and slots.machines[2].stopped == 3, 8.0)
	_notes.reels = slots.machines[2].stops.duplicate()
	_notes.prize = slots.machines[2].prize
	_notes.after_slots = _wallet.coins
	var was := BETTING
	while _game._level == null:
		await physics_frame
		if _game._level or not is_instance_valid(room) or not is_instance_valid(table) or not table.is_inside_tree():
			continue
		if table.stage == BETTING and table._at_stake == 0 and (table.my_seat() < 0 or table.seats[3].bet == 0) and Engine.get_physics_frames() % 30 == 0:
			table.bet(3, 25)
		if table.turn == 3 and table.my_seat() == 3 and _notes.hands.size() < 3 and Engine.get_physics_frames() % 20 == 0:
			table.move(0 if load("res://blackjack/blackjack_hand.gd").worth(table.seats[3].cards) < 14 else 1)
		_notes.leaked = _notes.leaked or table.stage in [1, PLAYING] and table.dealer_cards.size() == 2 and table.dealer_cards[1] != BACK
		if table.stage == PAYING and was != PAYING:
			_notes.hands.append([table.dealer_cards.duplicate(), table.seats[3].cards.duplicate(), table.seats[3].won])
		was = table.stage
		_notes.sat = _notes.sat or room.player.is_sitting()
		_notes.stake = table._at_stake
		_notes.before = _wallet.coins
	_notes.after = _wallet.coins
	var file := FileAccess.open(_notes_file + ".part", FileAccess.WRITE)
	file.store_string(var_to_str(_notes))
	file.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(_notes_file + ".part"), ProjectSettings.globalize_path(_notes_file))
	await _wait(1.0)
