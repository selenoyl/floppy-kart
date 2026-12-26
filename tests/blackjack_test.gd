extends SceneTree
## Blackjack: what hands are worth and pay, then a lot of hands at the table in
## the Break Room.
## Run: godot --headless --fixed-fps 60 --path . -s tests/blackjack_test.gd

const BETTING := 0
const PLAYING := 2
const PAYING := 4

var _failures := 0
var _hand: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, passed: bool, detail := "") -> void:
	print("  %s %s  %s" % ["ok  " if passed else "FAIL", what, detail])
	if not passed:
		_failures += 1


func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await physics_frame


## By rank, such as "A K 5". Suits don't matter.
func _cards(text: String) -> Array[int]:
	var cards: Array[int] = []
	for rank in text.split(" "):
		cards.append(["2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A"].find(rank) * 4)
	return cards


func _run() -> void:
	seed(5)
	load("res://menu/settings.gd").keeps_changes = false
	_hand = load("res://blackjack/blackjack_hand.gd")
	var worths := {"A K": 21, "A A": 12, "A 5 K": 16, "10 5 7": 22, "A A 9": 21, "2 3": 5}
	_check("hands are worth the right amount", worths.keys().all(func(text: String) -> bool: return _hand.worth(_cards(text)) == worths[text]))
	var pays := [["A K", "10 9", 25], ["A K", "A Q", 10], ["10 9", "10 8", 20], ["10 8", "10 8", 10], ["10 7", "10 8", 0], ["10 5 7", "10 6 9", 0], ["10 2", "10 6 9", 20], ["7 7 7", "A K", 0]]
	_check("and bets pay the right amount", pays.all(func(row: Array) -> bool: return _hand.pays(10, _cards(row[0]), _cards(row[1])) == row[2]))
	await _test_table()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_table() -> void:
	var wallet: GDScript = load("res://coins/wallet.gd")
	var room: Node = load("res://breakroom/break_room.tscn").instantiate()
	root.add_child(room)
	await _wait(1.0)
	var table: Node = room.get_node("Blackjack")
	var me: Node = room.player
	wallet.coins = 1000
	_check("the dealer is at work", room.get_node("Dealer/Brain").is_at_work())
	me.place_at(table.stool_at(1), table.yaw_at(1))
	await _wait(1.0)
	_check("standing by a stool opens the page", table.page.visible)
	table.bet(1, 50)
	_check("betting takes the seat and the coins", table.my_seat() == 1 and wallet.coins == 950)
	await _wait(0.3)
	_check("up on the stool", me.is_sitting())
	var hands := 0
	var is_right := true
	var before: int = wallet.coins
	for f in 60 * 240:
		await physics_frame
		if table.stage == PLAYING and table.turn == 1:
			table.move(0 if _hand.worth(table.seats[1].cards) < 15 else 1)
		if table.stage == PAYING and table.time_left > 4.4 and table._at_stake == 0 and table.seats[1].bet > 0:
			hands += 1
			var due: int = _hand.pays(table.seats[1].bet, table.seats[1].cards, table.dealer_cards)
			is_right = is_right and table.seats[1].won == due
			table._wait = 0.1
			table.time_left = 0.1
		if table.stage == BETTING and table.seats[1].bet == 0 and table._at_stake == 0:
			table.bet(1, 10)
	_check("plays hand after hand", hands > 15, "%d hands, %d coins" % [hands, wallet.coins])
	_check("each paid what it should", is_right)
	while table.stage != BETTING or table.seats[1].bet > 0:
		await physics_frame
		if table.turn == 1:
			table.move(1)
	var dealer: Node = room.get_node("Dealer")
	table.bet(1, 25)
	dealer.knock_out(Vector3(3, 5, 0))
	await _wait(3.0)
	_check("no dealing while the dealer is down", table.dealer_cards.is_empty())
	await _wait(22.0)
	_check("the dealer comes back to work", not table.dealer_cards.is_empty() or table.seats[1].bet == 0)
	while table.stage != BETTING:
		await physics_frame
		if table.turn == 1:
			table.move(1)
	var had: int = wallet.coins
	table.bet(1, 100)
	room.free()
	_check("a race gives the bet back", wallet.coins == had, "%d and %d" % [had, wallet.coins])
