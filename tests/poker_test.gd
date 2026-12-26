extends SceneTree
## The rules of poker: what beats what, whose turn it is and who gets the pot.
## Then a few hands at the table in the Break Room.
## Run: godot --headless --fixed-fps 60 --path . -s tests/poker_test.gd

const FOLD := 0
const CALL := 1
const RAISE := 2
const SHOWDOWN := 5

var _failures := 0
var _hand: GDScript
var _game_script: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(5)
	_hand = load("res://poker/poker_hand.gd")
	_game_script = load("res://poker/poker_game.gd")
	_test_hands()
	_test_side_pots()
	_test_many_hands()
	await _test_table()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(what: String, passed: bool, detail := "") -> void:
	print("  %s %s  %s" % ["ok  " if passed else "FAIL", what, detail])
	if not passed:
		_failures += 1


## "As Td" and so on.
func _cards(text: String) -> Array[int]:
	var cards: Array[int] = []
	for card in text.split(" "):
		cards.append("23456789TJQKA".find(card[0]) * 4 + "cdhs".find(card[1]))
	return cards


func _test_hands() -> void:
	# Each beats the one before it.
	var hands := [
		["7c 5d 4h 3s 2c 9d Jh", "Jack high"], ["2c 2d 5h 7s 9c Jd Kh", "Pair of twos"], ["Ac Ad 5h 7s 9c Jd 2h", "Pair of aces"],
		["Ac Ad 5h 7s 9c Kd 2h", "Pair of aces"], ["3c 3d 2h 2s 9c Jd Kh", "Threes and twos"], ["Kc Kd 9h 9s 4c 4d Ah", "Kings and nines"],
		["7c 7d 7h 2s 9c Jd Kh", "Three sevens"], ["Ac 2d 3h 4s 5c Jd Kh", "Straight to the five"], ["Tc Jd Qh Ks Ac Ad 2h", "Straight to the ace"],
		["2c 5c 7c 9c Jc Ad Ah", "Flush, jack high"], ["2c 2d 2h 3s 3c Jd Kh", "Full house, twos and threes"], ["Ac Ad Ah Ks Kc Kd 2h", "Full house, aces and kings"],
		["2c 2d 2h 2s Ac Jd Kh", "Four twos"], ["Ah 2h 3h 4h 5h Kd Kc", "Straight flush to the five"], ["Ts Js Qs Ks As 2d 2c", "Royal flush"],
	]
	var last := -1
	for hand: Array in hands:
		var worth: int = _hand.worth(_cards(hand[0]))
		_check(hand[1], worth > last and _hand.name_of(worth) == hand[1], _hand.name_of(worth))
		last = worth
	_check("the same five cards tie", _hand.worth(_cards("Tc Jd Qh Ks Ac 2d 3h")) == _hand.worth(_cards("Tc Jd Qh Ks Ac 4s 5s")))


func _test_side_pots() -> void:
	var game: RefCounted = _game_script.new()
	for i: int in [0, 3, 5]:
		game.seats[i].chips = {0: 20, 3: 60, 5: 100}[i]
	game.dealer = 5
	game.deal([0, 3, 5] as Array[int])
	_check("left of the blinds goes first", game.dealer == 0 and game.turn == 0, "dealer %d, turn %d" % [game.dealer, game.turn])
	game.seats[0].cards.assign(_cards("Ac Ad"))
	game.seats[3].cards.assign(_cards("Kc Kd"))
	game.seats[5].cards.assign(_cards("7c 2d"))
	game.move(RAISE, 999)
	game.move(RAISE, 999)
	game.move(CALL)
	_check("nobody is asked once they are all in", game.turn == -1)
	game._deck.assign(_cards("3s 4s 9d Jh Qh"))
	while game.stage != SHOWDOWN:
		game.go_on()
	_check("the short stack only wins its share", game.seats[0].chips == 60 and game.seats[3].chips == 80 and game.seats[5].chips == 40, str(game.seats.map(func(s: RefCounted) -> int: return s.chips)))


## Everyone does silly things for a while. The coins must add up.
func _test_many_hands() -> void:
	var game: RefCounted = _game_script.new()
	var is_even := true
	var longest := 0
	var hands := 0
	for go in 400:
		var players: Array[int] = []
		for i in randi_range(2, 8):
			players.append(i)
		for i in 8:
			game.seats[i].chips = randi_range(1, 100) if i in players else 0
		var total: int = game.seats.reduce(func(sum: int, s: RefCounted) -> int: return sum + s.chips, 0)
		game.deal(players)
		var moves := 0
		while game.stage != SHOWDOWN and moves < 500:
			moves += 1
			if game.turn < 0:
				game.go_on()
			elif randf() < 0.02:
				total -= game.leave(game.turn)
			else:
				game.move([FOLD, CALL, CALL, CALL, RAISE][randi() % 5], randi_range(0, 120))
		longest = maxi(longest, moves)
		hands += int(game.stage == SHOWDOWN)
		is_even = is_even and total == game.seats.reduce(func(sum: int, s: RefCounted) -> int: return sum + s.chips, 0)
	_check("every hand ends", hands == 400, "at most %d moves" % longest)
	_check("no coins appear or vanish", is_even)


func _wait(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await physics_frame


## Sits down with the regulars, gets knocked off the stool, and walks off again.
func _test_table() -> void:
	load("res://menu/settings.gd").keeps_changes = false
	var wallet: GDScript = load("res://coins/wallet.gd")
	# The first hundred pay extra, which would get in the way here.
	load("res://feats/feats.gd").add("coins", 100)
	wallet.coins = 60
	var room: Node = load("res://breakroom/break_room.tscn").instantiate()
	root.add_child(room)
	await _wait(1.5)
	var table: Node = room.get_node("Poker")
	var me: Node = room.player
	me.place_at(table.stool_at(2), 0.0)
	await _wait(1.0)
	_check("standing by a stool opens the page", table.page.visible and wallet.coins == 60)
	table.sit(2, 100)
	_check("no playing with coins you don't have", table.my_seat() == -1)
	table.sit(2, 50)
	await _wait(0.5)
	_check("a seat costs the buy-in", table.my_seat() == 2 and wallet.coins == 10 and me.is_sitting())
	var hands := 0
	var was_over := true
	var knows_others := false
	for i in 60 * 150:
		await physics_frame
		# Going broke isn't what this is about.
		table._game.seats[2].chips = maxi(table._game.seats[2].chips, 60)
		if table.turn == 2 and i % 30 == 0:
			table.move(CALL)
		var is_over: bool = table.stage in [0, SHOWDOWN]
		hands += int(was_over and not is_over and not table.places[2].cards.is_empty())
		was_over = is_over
		if table.stage != SHOWDOWN:
			knows_others = knows_others or [1, 4, 6].any(func(seat: int) -> bool: return table.places[seat].cards.any(func(card: int) -> bool: return card != 52))
		if hands >= 3 and table.stage == SHOWDOWN:
			break
	_check("hands get played", hands >= 3, "%d in a while" % hands)
	_check("others' cards stay secret until shown", not knows_others)
	for i in 60 * 60:
		await physics_frame
		if table.places[2].cards and table.turn != 2 and table.stage != SHOWDOWN:
			break
	me.go_limp(Vector3(3, 5, 0))
	await _wait(0.3)
	_check("a beating closes the page but keeps the seat", not table.page.visible and table.my_seat() == 2)
	await _wait(6.0)
	me.place_at(table.stool_at(2) + Vector3(0.3, 0, 0), 0.0)
	await _wait(1.5)
	_check("standing by it sits back down", table.page.visible and me.is_sitting() and table.my_seat() == 2)
	for i in 60 * 60:
		await physics_frame
		if table.stage == SHOWDOWN:
			break
	var stack: int = table.places[2].chips
	var pocket: int = wallet.coins
	var collected: float = load("res://feats/feats.gd").counts["coins"]
	table.page.close()
	_check("leaving pays out", table.my_seat() == -1 and wallet.coins == pocket + stack, "%d + %d = %d" % [pocket, stack, wallet.coins])
	_check("only winnings count as collected", load("res://feats/feats.gd").counts["coins"] == collected + maxi(stack - 50, 0))
	await _wait(1.0)
	if wallet.coins < 20:
		wallet.coins = 20
	table.sit(2, 20)
	await _wait(0.5)
	pocket = wallet.coins
	room.free()
	_check("a race starting pays back the hand", wallet.coins == pocket + 20, "%d and %d" % [pocket, wallet.coins])
