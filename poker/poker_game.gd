class_name PokerGame
extends RefCounted
## The rules of Texas hold'em, without a table, players or a clock. Whoever uses
## it calls deal(), then move() for the seat whose turn it is, and go_on() each
## time nobody has a turn.

enum Stage { WAITING, PREFLOP, FLOP, TURN, RIVER, SHOWDOWN }
enum Move { FOLD, CALL, RAISE }

const SEATS := 8
const SMALL := 2
const BIG := 4

class Seat:
	var chips := 0
	## This round, and in the whole hand.
	var bet := 0
	var put_in := 0
	var cards: Array[int] = []
	## Dealt in, and not folded.
	var is_in := false
	var has_moved := false
	var won := 0
	var worth := -1

var seats: Array[Seat] = []
var stage := Stage.WAITING
var board: Array[int] = []
var dealer := 0
## Whose turn it is, or -1.
var turn := -1
var to_call := 0
## The least anyone can raise by.
var raise_by := BIG

var _deck: Array[int] = []


func _init() -> void:
	for i in SEATS:
		seats.append(Seat.new())


func is_playing() -> bool:
	return stage in [Stage.PREFLOP, Stage.FLOP, Stage.TURN, Stage.RIVER]


func pot() -> int:
	return seats.reduce(func(sum: int, seat: Seat) -> int: return sum + seat.put_in, 0)


## Starts a hand between these seats, which must have chips.
func deal(players: Array[int]) -> void:
	_deck.assign(range(52))
	_deck.shuffle()
	board.clear()
	for seat in seats:
		seat.bet = 0
		seat.put_in = 0
		seat.won = 0
		seat.worth = -1
		seat.cards.clear()
		seat.is_in = false
		seat.has_moved = false
	for i in players:
		seats[i].is_in = true
		seats[i].cards.assign([_deck.pop_back(), _deck.pop_back()])
	stage = Stage.PREFLOP
	dealer = _next_in(dealer)
	var small := dealer if players.size() == 2 else _next_in(dealer)
	var big := _next_in(small)
	_pay(small, SMALL)
	_pay(big, BIG)
	to_call = BIG
	raise_by = BIG
	turn = _next_to_move(big)


## Raising is to an amount for this round, not by it.
func move(kind: Move, amount := 0) -> void:
	var seat := seats[turn]
	seat.has_moved = true
	match kind:
		Move.FOLD:
			seat.is_in = false
		Move.CALL:
			_pay(turn, to_call - seat.bet)
		Move.RAISE:
			var target := clampi(amount, mini(least_raise(), most_raise(turn)), most_raise(turn))
			if target > to_call:
				raise_by = maxi(raise_by, target - to_call)
				to_call = target
				for other in seats:
					other.has_moved = other == seat
			_pay(turn, target - seat.bet)
	if _count_in() == 1:
		_finish()
	else:
		turn = _next_to_move(turn)


func least_raise() -> int:
	return to_call + raise_by


func most_raise(which: int) -> int:
	return seats[which].bet + seats[which].chips


## Puts the next cards on the table, or settles it after the last.
func go_on() -> void:
	if stage == Stage.RIVER:
		_finish()
		return
	for seat in seats:
		seat.bet = 0
		seat.has_moved = false
	to_call = 0
	raise_by = BIG
	stage = (stage + 1) as Stage
	for i in 3 if stage == Stage.FLOP else 1:
		board.append(_deck.pop_back())
	turn = _next_to_move(dealer)


## Someone walked off. What they put in stays in the pot.
func leave(which: int) -> int:
	var seat := seats[which]
	if is_playing() and seat.is_in:
		if turn == which:
			move(Move.FOLD)
		else:
			seat.is_in = false
			if _count_in() == 1:
				_finish()
	var chips := seat.chips
	seat.chips = 0
	return chips


func _pay(which: int, amount: int) -> void:
	var seat := seats[which]
	amount = clampi(amount, 0, seat.chips)
	seat.chips -= amount
	seat.bet += amount
	seat.put_in += amount


func _count_in() -> int:
	return seats.reduce(func(sum: int, seat: Seat) -> int: return sum + int(seat.is_in), 0)


func _next_in(after: int) -> int:
	for i in range(1, SEATS + 1):
		if seats[(after + i) % SEATS].is_in:
			return (after + i) % SEATS
	return after


func _next_to_move(after: int) -> int:
	var able := 0
	for seat in seats:
		able += int(seat.is_in and seat.chips > 0)
	for i in range(1, SEATS + 1):
		var which := (after + i) % SEATS
		var seat := seats[which]
		if not seat.is_in or seat.chips == 0:
			continue
		# With everyone else all in, there is only a call left to make.
		if seat.bet < to_call or not seat.has_moved and able > 1:
			return which
	return -1


## Shares out the pot. Someone who is all in can only win as much from each of
## the others as they put in.
func _finish() -> void:
	turn = -1
	stage = Stage.SHOWDOWN
	var left: Array[int] = []
	for i in SEATS:
		if seats[i].is_in:
			left.append(i)
	if left.size() == 1:
		seats[left[0]].won = pot()
		seats[left[0]].chips += pot()
		return
	for i in left:
		seats[i].worth = PokerHand.worth(seats[i].cards + board)
	var levels := {}
	for i in left:
		levels[seats[i].put_in] = true
	var steps := levels.keys()
	steps.sort()
	var from := 0
	for step: int in steps:
		var upto: int = step if step != steps[-1] else 1 << 30
		var share := 0
		for seat in seats:
			share += mini(seat.put_in, upto) - mini(seat.put_in, from)
		var able := left.filter(func(i: int) -> bool: return seats[i].put_in >= step)
		var best: int = able.map(func(i: int) -> int: return seats[i].worth).max()
		var winners := able.filter(func(i: int) -> bool: return seats[i].worth == best)
		winners.sort_custom(func(a: int, b: int) -> bool: return posmod(a - dealer - 1, SEATS) < posmod(b - dealer - 1, SEATS))
		for i in winners.size():
			var part := share / winners.size() + int(i < share % winners.size())
			seats[winners[i]].won += part
			seats[winners[i]].chips += part
		from = step
