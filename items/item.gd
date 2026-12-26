class_name Item
## The things that come out of item crates.

enum Kind { NONE, PLUNGER, BLOWER, SODA, GOOSE, WRAP }

const COUNT := 5
const MODELS: Array[PackedScene] = [
	null, preload("res://items/plunger.tscn"), preload("res://items/blower.tscn"), preload("res://items/soda.tscn"),
	preload("res://items/goose.tscn"), preload("res://items/wrap.tscn"),
]
const ICONS: Array[Texture2D] = [
	null, preload("res://items/icons/plunger.png"), preload("res://items/icons/blower.png"),
	preload("res://items/icons/soda.png"), preload("res://items/icons/goose.png"), preload("res://items/icons/wrap.png"),
]
## How often each comes up, for whoever is first and whoever is last.
const ODDS_FIRST: Array[float] = [0.0, 1.0, 1.5, 1.0, 0.7, 2.0]
const ODDS_LAST: Array[float] = [0.0, 2.0, 0.8, 2.2, 1.6, 0.6]


## Picks an item. place_share is 0 for the leader and 1 for whoever is last.
static func draw(place_share: float) -> Kind:
	var odds: Array[float] = []
	var total := 0.0
	for i in COUNT + 1:
		odds.append(lerpf(ODDS_FIRST[i], ODDS_LAST[i], place_share))
		total += odds[i]
	var roll := randf() * total
	for i in COUNT + 1:
		roll -= odds[i]
		if roll < 0.0:
			return i as Kind
	return Kind.SODA
