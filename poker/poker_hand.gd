class_name PokerHand
## What a poker hand is worth. Cards are numbers: four suits of each rank, from
## the twos up to the aces.

enum Kind { HIGH_CARD, PAIR, TWO_PAIR, THREE, STRAIGHT, FLUSH, FULL_HOUSE, FOUR, STRAIGHT_FLUSH }

const RANKS := 13
const SUITS := 4
const ACE := 12
const ONE: Array[String] = ["two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "jack", "queen", "king", "ace"]
const MANY: Array[String] = ["twos", "threes", "fours", "fives", "sixes", "sevens", "eights", "nines", "tens", "jacks", "queens", "kings", "aces"]


static func rank_of(card: int) -> int:
	return card >> 2


static func suit_of(card: int) -> int:
	return card & 3


## The best five of up to seven cards. A higher number wins.
static func worth(cards: Array[int]) -> int:
	var counts: Array[int] = []
	counts.resize(RANKS)
	var suits: Array[int] = [0, 0, 0, 0]
	var sizes: Array[int] = [0, 0, 0, 0]
	var all := 0
	for card in cards:
		var bit := 1 << (card >> 2)
		counts[card >> 2] += 1
		suits[card & 3] |= bit
		sizes[card & 3] += 1
		all |= bit
	var flush := -1
	for suit in SUITS:
		if sizes[suit] >= 5:
			flush = suit
	if flush >= 0:
		var top := _straight_in(suits[flush])
		if top >= 0:
			return _score(Kind.STRAIGHT_FLUSH, [top])
	var fours := -1
	var threes: Array[int] = []
	var pairs: Array[int] = []
	var singles: Array[int] = []
	for rank in range(ACE, -1, -1):
		match counts[rank]:
			4: fours = rank
			3: threes.append(rank)
			2: pairs.append(rank)
			1: singles.append(rank)
	if fours >= 0:
		var rest: int = ([] + threes + pairs + singles).max() if cards.size() > 4 else 0
		return _score(Kind.FOUR, [fours, rest])
	if threes and (threes.size() > 1 or pairs):
		return _score(Kind.FULL_HOUSE, [threes[0], maxi(threes[1] if threes.size() > 1 else -1, pairs[0] if pairs else -1)])
	if flush >= 0:
		return _score(Kind.FLUSH, _highest_in(suits[flush], 5))
	var straight := _straight_in(all)
	if straight >= 0:
		return _score(Kind.STRAIGHT, [straight])
	if threes:
		return _score(Kind.THREE, [threes[0]] + singles.slice(0, 2))
	if pairs.size() > 1:
		var spare: Array = pairs.slice(2) + singles
		return _score(Kind.TWO_PAIR, [pairs[0], pairs[1]] + ([spare.max()] if spare else []))
	if pairs:
		return _score(Kind.PAIR, [pairs[0]] + singles.slice(0, 3))
	return _score(Kind.HIGH_CARD, singles.slice(0, 5))


static func kind_of(score: int) -> Kind:
	return (score >> 20) as Kind


static func name_of(score: int) -> String:
	var first := score >> 16 & 15
	var second := score >> 12 & 15
	match kind_of(score):
		Kind.PAIR: return "Pair of %s" % MANY[first]
		Kind.TWO_PAIR: return "%s and %s" % [MANY[first].capitalize(), MANY[second]]
		Kind.THREE: return "Three %s" % MANY[first]
		Kind.STRAIGHT: return "Straight to the %s" % ONE[first]
		Kind.FLUSH: return "Flush, %s high" % ONE[first]
		Kind.FULL_HOUSE: return "Full house, %s and %s" % [MANY[first], MANY[second]]
		Kind.FOUR: return "Four %s" % MANY[first]
		Kind.STRAIGHT_FLUSH: return "Royal flush" if first == ACE else "Straight flush to the %s" % ONE[first]
	return "%s high" % ONE[first].capitalize()


static func _score(kind: Kind, ranks: Array) -> int:
	var score := int(kind)
	for i in 5:
		score = score << 4 | (int(ranks[i]) if i < ranks.size() else 0)
	return score


## The highest card of a straight, or -1. An ace also counts as a one.
static func _straight_in(ranks: int) -> int:
	for top in range(ACE, 3, -1):
		if ranks >> (top - 4) & 31 == 31:
			return top
	return 3 if ranks & 0b1000000001111 == 0b1000000001111 else -1


static func _highest_in(ranks: int, many: int) -> Array:
	var found := []
	for rank in range(ACE, -1, -1):
		if ranks >> rank & 1 and found.size() < many:
			found.append(rank)
	return found
