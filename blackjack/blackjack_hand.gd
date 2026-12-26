class_name BlackjackHand
## What a blackjack hand is worth. Cards are numbered as in PokerHand.

const BEST := 21


## As high as it goes without going over, if it can.
static func worth(cards: Array[int]) -> int:
	var total := 0
	var has_ace := false
	for card in cards:
		var rank := PokerHand.rank_of(card)
		has_ace = has_ace or rank == PokerHand.ACE
		total += 1 if rank == PokerHand.ACE else mini(rank + 2, 10)
	return total + 10 if has_ace and total + 10 <= BEST else total


static func is_blackjack(cards: Array[int]) -> bool:
	return cards.size() == 2 and worth(cards) == BEST


## What comes back for a bet: nothing, the same, double, or two and a half times
## as much for a blackjack.
static func pays(bet: int, hand: Array[int], dealer: Array[int]) -> int:
	var mine := worth(hand)
	var theirs := worth(dealer)
	if mine > BEST:
		return 0
	if is_blackjack(hand) != is_blackjack(dealer):
		return floori(bet * 2.5) if is_blackjack(hand) else 0
	if theirs > BEST or mine > theirs:
		return bet * 2
	return bet if mine == theirs else 0
