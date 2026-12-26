extends Node
## Lets the two copies of the game in an online test take turns.

var turn := 0
var notes := {}


@rpc("any_peer", "reliable", "call_local")
func take_turn(number: int) -> void:
	turn = number


@rpc("any_peer", "reliable")
func report(more: Dictionary) -> void:
	notes.merge(more, true)
	notes.reports = notes.get("reports", 0) + 1
