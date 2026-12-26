class_name PokerBot
extends RefCounted
## How a regular plays poker: imagines how the hand could end a number of times,
## then mostly acts on that.

const HANDS := 90
const MOST_FOES := 3

var is_ready: bool:
	get:
		return _played >= HANDS

## How much worse than fair a call it will still make, and how often it bluffs.
var _looseness := 0.0
var _bluffs := 0.0
var _played := 0
var _wins := 0.0
var _foes := 1


func _init(which: int) -> void:
	_looseness = [0.02, 0.1, 0.05][which % 3]
	_bluffs = [0.03, 0.08, 0.16][which % 3]


func start_thinking(foes: int) -> void:
	_played = 0
	_wins = 0.0
	_foes = clampi(foes, 1, MOST_FOES)


## Imagines a few more. Spread out, so nobody notices.
func think(cards: Array[int], board: Array[int], hands: int) -> void:
	var rest := range(52).filter(func(card: int) -> bool: return card not in cards and card not in board)
	for i in hands:
		var drawn: Array[int] = []
		while drawn.size() < 5 - board.size() + _foes * 2:
			var card: int = rest.pick_random()
			if card not in drawn:
				drawn.append(card)
		var whole: Array[int] = board + drawn.slice(_foes * 2)
		var mine := PokerHand.worth(cards + whole)
		var share := 1.0
		for foe in _foes:
			var theirs := PokerHand.worth(drawn.slice(foe * 2, foe * 2 + 2) + whole)
			if theirs > mine:
				share = 0.0
				break
			elif theirs == mine:
				share *= 0.5
		_wins += share
		_played += 1


## What to do, as a move and an amount.
func decide(game: PokerGame, which: int) -> Array:
	var seat := game.seats[which]
	var chance := _wins / maxi(_played, 1)
	# 1 is an average hand against this many.
	var strength := chance * (_foes + 1)
	var owed := mini(game.to_call - seat.bet, seat.chips)
	var pot := game.pot()
	var wants_raise := strength > 1.45 and randf() < 0.55 or randf() < _bluffs
	if wants_raise and seat.chips > owed:
		var size := pot * randf_range(0.35, 0.8) * (1.4 if strength > 2.0 else 1.0)
		var target := game.to_call + maxi(roundi(size / 2.0) * 2, game.raise_by)
		# Not much point in keeping a handful of chips back.
		if target > game.most_raise(which) * 0.75 and strength > 1.6:
			target = game.most_raise(which)
		if target < game.most_raise(which) or strength > 1.6:
			return [PokerGame.Move.RAISE, target]
	if owed <= 0 or chance + _looseness > float(owed) / (pot + owed):
		return [PokerGame.Move.CALL, 0]
	return [PokerGame.Move.FOLD, 0]
