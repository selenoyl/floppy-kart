class_name Item
## The things that come out of item crates.

enum Kind { NONE, PLUNGER, BLOWER, SODA, GOOSE, WRAP, GREASE, AIRBAG, BOWLING, SPRING, TOOLBOX, GLOVE, PIE, GLUE, MALFUNCTION, CLUB, LID, CHICKEN, BLUNDERBUSS, TENNIS, CUE, JETPACK, GOLDEN_WHEEL, RIFLE, BAZOOKA, SNIPER, GRENADE, DYNAMITE, MACHINE_GUN, MINE }

## How many come out of crates, besides the golden wheel. The rest are weapons.
const COUNT := 14
const MODELS: Array[PackedScene] = [
	null, preload("res://items/plunger.tscn"), preload("res://items/blower.tscn"), preload("res://items/soda.tscn"),
	preload("res://items/goose.tscn"), preload("res://items/wrap.tscn"),
	preload("res://items/grease.tscn"), preload("res://items/airbag.tscn"), preload("res://items/bowling.tscn"),
	preload("res://items/spring.tscn"), preload("res://items/toolbox.tscn"), preload("res://items/glove.tscn"),
	preload("res://items/pie.tscn"), preload("res://items/glue.tscn"), preload("res://items/malfunction.tscn"),
	preload("res://items/club.tscn"), preload("res://items/lid.tscn"), preload("res://items/chicken.tscn"),
	preload("res://items/blunderbuss.tscn"), preload("res://items/tennis.tscn"), preload("res://items/cue.tscn"),
	preload("res://items/jetpack.tscn"), preload("res://items/golden_wheel.tscn"),
	preload("res://items/rifle.tscn"), preload("res://items/bazooka.tscn"), preload("res://items/sniper.tscn"),
	preload("res://items/grenade.tscn"), preload("res://items/dynamite.tscn"),
	preload("res://items/machine_gun.tscn"), preload("res://items/mine.tscn"),
]
## Spilled grease looks nothing like the can.
const PUDDLE := preload("res://items/puddle.tscn")
const ICONS: Array[Texture2D] = [
	null, preload("res://items/icons/plunger.png"), preload("res://items/icons/blower.png"),
	preload("res://items/icons/soda.png"), preload("res://items/icons/goose.png"), preload("res://items/icons/wrap.png"),
	preload("res://items/icons/grease.png"), preload("res://items/icons/airbag.png"), preload("res://items/icons/bowling.png"),
	preload("res://items/icons/spring.png"), preload("res://items/icons/toolbox.png"), preload("res://items/icons/glove.png"),
	preload("res://items/icons/pie.png"), preload("res://items/icons/glue.png"), preload("res://items/icons/malfunction.png"),
	preload("res://items/icons/club.png"), preload("res://items/icons/lid.png"), preload("res://items/icons/chicken.png"),
	preload("res://items/icons/blunderbuss.png"), preload("res://items/icons/tennis.png"), preload("res://items/icons/cue.png"),
	preload("res://items/icons/jetpack.png"), preload("res://items/icons/golden_wheel.png"),
	preload("res://items/icons/rifle.png"), preload("res://items/icons/bazooka.png"), preload("res://items/icons/sniper.png"),
	preload("res://items/icons/grenade.png"), preload("res://items/icons/dynamite.png"),
	preload("res://items/icons/machine_gun.png"), preload("res://items/icons/mine.png"),
]
## How often each comes up, for whoever is first and whoever is last.
const ODDS_FIRST: Array[float] = [0.0, 1.0, 1.5, 1.0, 0.7, 2.0, 2.0, 1.5, 0.6, 0.8, 1.2, 0.6, 0.8, 0.9, 0.15]
const ODDS_LAST: Array[float] = [0.0, 2.0, 0.8, 2.2, 1.6, 0.6, 0.4, 0.8, 1.6, 1.4, 0.9, 1.7, 1.5, 1.5, 0.45]

## The golden wheel is drawn for first. This is how likely it is, for the same two.
const GOLDEN_CHANCE := Vector2(0.005, 0.05)


## Picks an item. place_share is 0 for the leader and 1 for whoever is last.
## Malfunctions come up malfunction_share times as often as usual.
static func draw(place_share: float, malfunction_share := 1.0) -> Kind:
	if randf() < lerpf(GOLDEN_CHANCE.x, GOLDEN_CHANCE.y, place_share):
		return Kind.GOLDEN_WHEEL
	var odds: Array[float] = []
	var total := 0.0
	for i in COUNT + 1:
		odds.append(lerpf(ODDS_FIRST[i], ODDS_LAST[i], place_share) * (malfunction_share if i == Kind.MALFUNCTION else 1.0))
		total += odds[i]
	var roll := randf() * total
	for i in COUNT + 1:
		roll -= odds[i]
		if roll < 0.0:
			return i as Kind
	return Kind.SODA
